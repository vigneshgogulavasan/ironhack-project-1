resource "aws_security_group" "web_server" {
  name        = "web-server-security-group"
  description = "Security group for web server"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "votingapp-web-security-group"
  }
}

# Allow Vote application
resource "aws_vpc_security_group_ingress_rule" "web_http" {
  security_group_id = aws_security_group.web_server.id

  description = "Allow HTTP from internet"
  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
}

# Allow Result application
resource "aws_vpc_security_group_ingress_rule" "web_result" {
  security_group_id = aws_security_group.web_server.id

  description = "Allow Result from internet"
  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 8080
  to_port     = 8080
  ip_protocol = "tcp"
}

# SSH access from your IP
resource "aws_vpc_security_group_ingress_rule" "web_ssh" {
  security_group_id = aws_security_group.web_server.id

  description = "SSH from administrator IP"
  cidr_ipv4   = var.my_ip_cidr
  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "web_outbound" {
  security_group_id = aws_security_group.web_server.id

  description = "Allow outbound traffic"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}




resource "aws_security_group" "data_server" {
  name        = "data-server-security-group"
  description = "Security group for database server"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "votingapp-data-security-group"
  }
}

# Redis access from web server
resource "aws_vpc_security_group_ingress_rule" "redis_from_web" {
  security_group_id = aws_security_group.data_server.id

  description                  = "Redis access from web server"
  referenced_security_group_id = aws_security_group.web_server.id

  from_port   = 6379
  to_port     = 6379
  ip_protocol = "tcp"
}

# Redis access from worker server
resource "aws_vpc_security_group_ingress_rule" "redis_from_worker" {
  security_group_id = aws_security_group.data_server.id

  description                  = "Redis access from worker server"
  referenced_security_group_id = aws_security_group.worker_server.id

  from_port   = 6379
  to_port     = 6379
  ip_protocol = "tcp"
}

# PostgreSQL access from web server
resource "aws_vpc_security_group_ingress_rule" "postgres_from_web" {
  security_group_id = aws_security_group.data_server.id

  description                  = "PostgreSQL access from web server"
  referenced_security_group_id = aws_security_group.web_server.id

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"
}

# PostgreSQL access from worker server
resource "aws_vpc_security_group_ingress_rule" "postgres_from_worker" {
  security_group_id = aws_security_group.data_server.id

  description                  = "PostgreSQL access from worker server"
  referenced_security_group_id = aws_security_group.worker_server.id

  from_port   = 5432
  to_port     = 5432
  ip_protocol = "tcp"
}


resource "aws_vpc_security_group_ingress_rule" "data_ssh" {
  security_group_id = aws_security_group.data_server.id

  description                  = "SSH from web jump host"
  referenced_security_group_id = aws_security_group.web_server.id

  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "data_outbound" {
  security_group_id = aws_security_group.data_server.id

  description = "Allow outbound traffic"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}







resource "aws_security_group" "worker_server" {
  name        = "worker-server-security-group"
  description = "Security group for worker server"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "votingapp-worker-security-group"
  }
}

resource "aws_vpc_security_group_ingress_rule" "worker_ssh" {
  security_group_id = aws_security_group.worker_server.id

  description                  = "SSH from web jump host"
  referenced_security_group_id = aws_security_group.web_server.id

  from_port   = 22
  to_port     = 22
  ip_protocol = "tcp"
}

# We don't need ingress rule on the worker security group because AWS Security Groups are stateful. so, AWS automatically allows the response traffic.

resource "aws_vpc_security_group_egress_rule" "worker_outbound" {
  security_group_id = aws_security_group.worker_server.id

  description = "Allow outbound traffic"
  cidr_ipv4   = "0.0.0.0/0"
  ip_protocol = "-1"
}

