terraform {
  backend "s3" {
    bucket = "my-private-bucket-85e8700d"
    key = "Statefile/terraform.tfstate"
    region = "ap-south-1"
    use_lockfile = true
    encrypt = true
  }
}