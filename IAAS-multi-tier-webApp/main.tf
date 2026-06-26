module "webapp-vpc" {
  source      = "../modules/terraform-aws"
  vpc_name    = "webapp-vpc"
  zns         = ["us-east-1a", "us-east-1b"]
  script_path = path.module
}
