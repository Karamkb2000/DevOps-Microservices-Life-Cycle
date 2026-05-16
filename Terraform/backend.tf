terraform {
  backend "s3" {
    bucket         = "my-terraform-state-bucket-1234566"
    key            = "devops/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}