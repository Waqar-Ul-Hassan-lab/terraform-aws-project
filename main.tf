// =========== creating VPC and Subnets =========== //

resource "aws_vpc" "myVPC" {
  cidr_block = var.cidr
}

resource "aws_subnet" "sub1" {
  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = "10.0.0.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
}

resource "aws_subnet" "sub2" {
  vpc_id                  = aws_vpc.myVPC.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1b"
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.myVPC.id
}

resource "aws_route_table" "RT" {
  vpc_id = aws_vpc.myVPC.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table_association" "rta1" {
  subnet_id      = aws_subnet.sub1.id
  route_table_id = aws_route_table.RT.id
}

resource "aws_route_table_association" "rta2" {
  subnet_id      = aws_subnet.sub2.id
  route_table_id = aws_route_table.RT.id
}

// ================= SECURITY GROUP (FIXED) ================= //

resource "aws_security_group" "webSg" {
  name   = "web"
  vpc_id = aws_vpc.myVPC.id

  #  very important note : when open ip of ec2 instances, make sure
  #  they are running using the http protocol not https

  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # 🔥 FIX: same issue fixed
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] # 🔥 FIX: was VPC CIDR (blocked internet)
  }

  tags = {
    Name = "Web-sg"
  }
}

// ================= S3 BUCKET ================= //

data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "demoBucket" {
  bucket = "terraform-bucket-${data.aws_caller_identity.current.account_id}-project"
}


resource "aws_s3_bucket_versioning" "versioning_demoBucket" {
  bucket = aws_s3_bucket.demoBucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_ownership_controls" "demoBucket" {
  bucket = aws_s3_bucket.demoBucket.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "demoBucket" {
  bucket = aws_s3_bucket.demoBucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

// ================= AMI (Amazon Machine Image) ================= //

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-*-22.04-amd64-server-*"]
  }
}

// ================= EC2 INSTANCES ================= //

locals {
  instances = {
    server1 = {
      subnet   = aws_subnet.sub1.id
      userdata = "userdata1.sh"
    }

    server2 = {
      subnet   = aws_subnet.sub2.id
      userdata = "userdata2.sh"
    }
  }
}

resource "aws_instance" "servers" {
  for_each = local.instances

  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  vpc_security_group_ids = [aws_security_group.webSg.id]
  subnet_id              = each.value.subnet

  user_data_base64 = base64encode(file(each.value.userdata))

  tags = {
    Name = each.key
  }
}

// ================= Load Balancer ================= //

resource "aws_lb" "my-alb" {
  name               = "my-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.webSg.id]
  subnets            = [aws_subnet.sub1.id, aws_subnet.sub2.id]
}

resource "aws_lb_target_group" "tg" {
  name     = "myTG"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.myVPC.id

  health_check {
    path = "/"
    port = "traffic-port"
  }
}

# arn stands for amazon resource name
resource "aws_lb_target_group_attachment" "attachment" {
  for_each = aws_instance.servers

  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = each.value.id
  port             = 80

}

resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.my-alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    target_group_arn = aws_lb_target_group.tg.arn
    type             = "forward"
  }
}

output "loadbalancerdns" {
  value = aws_lb.my-alb.dns_name
}