output "instance_id" {
  description = "HeroX EC2 instance ID"
  value       = aws_instance.herox.id
}

output "public_ip" {
  description = "HeroX EC2 public IPv4 address"
  value       = aws_instance.herox.public_ip
}

output "public_dns" {
  description = "HeroX EC2 public DNS"
  value       = aws_instance.herox.public_dns
}

output "application_url" {
  description = "Public URL of the HeroX frontend"
  value       = "http://${aws_instance.herox.public_ip}"
}
