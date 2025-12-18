variable "region" { default = "ap-south-1" }
variable "vpc_cidr" { default = "10.24.0.0/24" }
variable "public_subnet_cidr" { default = "10.24.0.0/26" }
variable "public_2_subnet_cidr" {
  default = "10.24.0.128/26"
}
variable "private_subnet_cidr" { default = "10.24.0.64/26" }
variable "my_ip_cidr" { description = "Your public IP with /32" }
variable "key_name" { description = "Existing EC2 Key Pair" }
variable "windows_ami" { 
    description = "Windows Server 2022 AMI"
    type = string
 }