resource "aws_ecs_cluster" "web" {
  name = var.name
  tags = { Environment = "dev" }
}
