module "web" {
  source              = "./modules/fargate"
  name                = "dme-dev-web"
  image               = var.image
  subnet_ids          = var.subnet_ids
  security_group_ids  = var.security_group_ids
  execution_role_arn  = var.execution_role_arn
  desired_count       = 2
}
