mock_provider "aws" {}

variables {
  image = "123456789012.dkr.ecr.us-west-2.amazonaws.com/web:git-a1b2c3"
  subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1", "subnet-0123456789abcdef2"]
  security_group_ids = ["sg-0123456789abcdef0"]
  execution_role_arn = "arn:aws:iam::123456789012:role/dme-dev-ecs-execution"
}

run "root_wiring" {
  command = plan
  assert {
    condition = output.cluster_name == "dme-dev-web" && output.service_name == "dme-dev-web"
    error_message = "Root module should expose the dev cluster and service names."
  }
}

run "fargate_contract" {
  command = plan
  module {
    source = "./modules/fargate"
  }
  variables {
    name          = "dme-dev-web"
    desired_count = 2
  }
  assert {
    condition = (
      aws_ecs_task_definition.web.family == var.name &&
      contains(aws_ecs_task_definition.web.requires_compatibilities, "FARGATE") &&
      aws_ecs_task_definition.web.network_mode == "awsvpc" &&
      aws_ecs_task_definition.web.cpu == "256" &&
      aws_ecs_task_definition.web.memory == "512" &&
      aws_ecs_task_definition.web.execution_role_arn == var.execution_role_arn
    )
    error_message = "Expected the Fargate task size, network mode and execution role."
  }
  assert {
    condition = (
      jsondecode(aws_ecs_task_definition.web.container_definitions)[0].image == var.image &&
      jsondecode(aws_ecs_task_definition.web.container_definitions)[0].portMappings[0].containerPort == 80 &&
      jsondecode(aws_ecs_task_definition.web.container_definitions)[0].essential
    )
    error_message = "Expected the specified image, essential flag and web port."
  }
  assert {
    condition = (
      aws_ecs_service.web.launch_type == "FARGATE" &&
      aws_ecs_service.web.desired_count == 2 &&
      toset(one(aws_ecs_service.web.network_configuration).subnets) == toset(var.subnet_ids) &&
      toset(one(aws_ecs_service.web.network_configuration).security_groups) == toset(var.security_group_ids) &&
      !one(aws_ecs_service.web.network_configuration).assign_public_ip
    )
    error_message = "Expected two Fargate tasks in the supplied private subnets and security group."
  }
}
