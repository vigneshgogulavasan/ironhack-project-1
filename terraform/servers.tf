# The three servers. Tag Name them web-server, worker-server and data-server so the whole class talks about the same machines.

#################Pending
# Encrypt EBS storage




data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_instance" "web" {
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.public.id
  associate_public_ip_address = true

  # Attach the security group created in TODO 3
  vpc_security_group_ids = [aws_security_group.web_server.id]

  # Require IMDSv2
  metadata_options {
    http_tokens = "required"
  }

  key_name = aws_key_pair.votingapp.key_name

  # Execute the user data template
  user_data = <<-EOF
    ${templatefile("${path.module}/userdata/web.sh.tftpl", {
      redis_host   = aws_instance.data.private_ip
      redis_port   = 6379
      service_file = file("${path.module}/../systemd/vote.service")
    })}

    ${templatefile("${path.module}/userdata/result.sh.tftpl", {
      port = 8080
      PG_HOST = aws_instance.data.private_ip
      service_file = file("${path.module}/../systemd/result.service")
    })}
  EOF

tags = {
  Name = "web-server"
}

# Ensure the internet gateway route exists before EC2 boots
depends_on = [
  aws_route_table_association.public
]
}


resource "aws_instance" "data" {
  ami           = data.aws_ssm_parameter.ubuntu.value
  instance_type = "t3.micro"

  subnet_id = aws_subnet.private.id

  # Attach the security group created in TODO 3
  vpc_security_group_ids = [aws_security_group.data_server.id]

  associate_public_ip_address = false

  key_name = aws_key_pair.votingapp.key_name

  metadata_options {
    http_tokens = "required"
  }

  user_data = templatefile("${path.module}/userdata/data.sh.tftpl", {
    vpc_cidr = aws_vpc.main.cidr_block
    db_password = var.db_password
  })

  depends_on = [
    aws_route_table_association.private,
    aws_nat_gateway.this

  ]

  tags = {
    Name = "data-server"
  }
}


resource "aws_instance" "worker" {
  ami           = data.aws_ssm_parameter.ubuntu.value
  instance_type = "t3.micro"

  subnet_id = aws_subnet.private.id

  # Attach the security group created in TODO 3
  vpc_security_group_ids = [aws_security_group.worker_server.id]

  associate_public_ip_address = false

  key_name = aws_key_pair.votingapp.key_name

  metadata_options {
    http_tokens = "required"
  }

  user_data = templatefile("${path.module}/userdata/worker.sh.tftpl", {
    db_host     = aws_instance.data.private_ip
    db_username = "postgres"
    db_password = "postgres"
    db_name     = "postgres"

    redis_host   = aws_instance.data.private_ip
    service_file = file("${path.module}/../systemd/worker.service")
    }
  )

  depends_on = [
    aws_nat_gateway.this
  ]

  tags = {
    Name = "worker-server"
  }

}