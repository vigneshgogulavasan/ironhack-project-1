# Outputs: whatever you need to reach and use your servers (the public address, the private addresses, the two URLs...).
# Web server public IP
output "web_server_public_ip" {
  description = "Public IP address of the web server"
  value       = aws_instance.web.public_ip
}

# Web server private IP
output "web_server_private_ip" {
  description = "Private IP address of the web server"
  value       = aws_instance.web.private_ip
}

# Data server private IP
output "data_server_private_ip" {
  description = "Private IP address of the data server"
  value       = aws_instance.data.private_ip
}

# Worker server private IP
output "worker_server_private_ip" {
  description = "Private IP address of the worker server"
  value       = aws_instance.worker.private_ip
}