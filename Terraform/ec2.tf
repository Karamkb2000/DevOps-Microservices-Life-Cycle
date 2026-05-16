# =========================
# KUBERNETES MASTER
# =========================

resource "aws_instance" "k8s_master" {
  ami           = var.ec2_ami
  instance_type = "t3.medium"

  subnet_id = aws_subnet.private_1.id

  vpc_security_group_ids = [
    aws_security_group.k8s_sg.id
  ]

  tags = {
    Name = "k8s-master"
  }
}

# =========================
# KUBERNETES WORKER 1
# =========================

resource "aws_instance" "k8s_worker_1" {
  ami           = var.ec2_ami
  instance_type = "t3.medium"

  subnet_id = aws_subnet.private_2.id

  vpc_security_group_ids = [
    aws_security_group.k8s_sg.id
  ]

  tags = {
    Name = "k8s-worker-1"
  }
}

# =========================
# KUBERNETES WORKER 2
# =========================

resource "aws_instance" "k8s_worker_2" {
  ami           = var.ec2_ami
  instance_type = "t3.medium"

  subnet_id = aws_subnet.private_1.id

  vpc_security_group_ids = [
    aws_security_group.k8s_sg.id
  ]

  tags = {
    Name = "k8s-worker-2"
  }
}

# =========================
# JENKINS SERVER
# =========================

resource "aws_instance" "jenkins" {
  ami           = var.ec2_ami
  instance_type = "t3.small"

  subnet_id = aws_subnet.private_2.id

  vpc_security_group_ids = [
    aws_security_group.k8s_sg.id
  ]

  tags = {
    Name = "jenkins-server"
  }
}