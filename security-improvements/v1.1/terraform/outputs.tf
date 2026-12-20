output "instance_id" { value = aws_instance.v11.id }
output "public_ip" { value = aws_instance.v11.public_ip }
output "application_url" { value = "http://${aws_instance.v11.public_ip}" }
