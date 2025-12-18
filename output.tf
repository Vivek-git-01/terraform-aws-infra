output "public_instance_ip" {
  value = aws_instance.public_win.public_ip
}

output "private_instance_ip" {
  value = aws_instance.private_win.private_ip
}

# output "alb_dns" {
#   value = aws_lb.alb.dns_name
# }
    