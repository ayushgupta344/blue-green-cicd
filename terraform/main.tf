
# Discover available Availability Zones in the selected AWS region.
data "aws_availability_zones" "available" {
  state = "available"
}

# Create the main project VPC.
resource "aws_vpc" "main" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# Internet Gateway for public subnet connectivity.
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# Public subnet in Availability Zone 1.
resource "aws_subnet" "public_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-a"
    Tier = "Public"
  }
}

# Public subnet in Availability Zone 2.
resource "aws_subnet" "public_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.20.2.0/24"
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-b"
    Tier = "Public"
  }
}

# Private subnet in Availability Zone 1.
resource "aws_subnet" "private_a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.20.11.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-private-a"
    Tier = "Private"
  }
}

# Private subnet in Availability Zone 2.
resource "aws_subnet" "private_b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.20.12.0/24"
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-private-b"
    Tier = "Private"
  }
}

# Public route table.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# Send public subnet internet traffic through the Internet Gateway.
resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

# Associate public subnet A with the public route table.
resource "aws_route_table_association" "public_a" {
  subnet_id      = aws_subnet.public_a.id
  route_table_id = aws_route_table.public.id
}

# Associate public subnet B with the public route table.
resource "aws_route_table_association" "public_b" {
  subnet_id      = aws_subnet.public_b.id
  route_table_id = aws_route_table.public.id
}

# Private route table A.
# No internet route is added at this stage.
resource "aws_route_table" "private_a" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-private-a-rt"
  }
}

# Private route table B.
resource "aws_route_table" "private_b" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-private-b-rt"
  }
}

resource "aws_route_table_association" "private_a" {
  subnet_id      = aws_subnet.private_a.id
  route_table_id = aws_route_table.private_a.id
}

resource "aws_route_table_association" "private_b" {
  subnet_id      = aws_subnet.private_b.id
  route_table_id = aws_route_table.private_b.id
}

# Elastic IP for NAT Gateway in Availability Zone A
resource "aws_eip" "nat_a" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip-a"
  }
}

# Elastic IP for NAT Gateway in Availability Zone B
resource "aws_eip" "nat_b" {
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-nat-eip-b"
  }
}

# NAT Gateway in Public Subnet A
resource "aws_nat_gateway" "nat_a" {
  allocation_id = aws_eip.nat_a.id
  subnet_id     = aws_subnet.public_a.id

  depends_on = [
    aws_internet_gateway.main
  ]

  tags = {
    Name = "${var.project_name}-nat-a"
  }
}

# NAT Gateway in Public Subnet B
resource "aws_nat_gateway" "nat_b" {
  allocation_id = aws_eip.nat_b.id
  subnet_id     = aws_subnet.public_b.id

  depends_on = [
    aws_internet_gateway.main
  ]

  tags = {
    Name = "${var.project_name}-nat-b"
  }
}

# Route private subnet A through NAT Gateway A
resource "aws_route" "private_a_internet" {
  route_table_id         = aws_route_table.private_a.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_a.id
}

# Route private subnet B through NAT Gateway B
resource "aws_route" "private_b_internet" {
  route_table_id         = aws_route_table.private_b.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat_b.id
}

module "security" {
  source = "./modules/security"

  vpc_id       = aws_vpc.main.id
  project_name = var.project_name
  app_port     = var.app_port
}



module "s3" {
  source = "./modules/s3"

  project_name = var.project_name
  environment  = var.environment
}


module "iam" {
  source = "./modules/iam"

  project_name          = var.project_name
  environment           = var.environment
  artifact_bucket_arn   = module.s3.artifact_bucket_arn
  aws_region            = var.aws_region
  github_connection_arn = var.github_connection_arn
}

module "load_balancer" {
  source = "./modules/load-balancer"

  project_name          = var.project_name
  vpc_id                = aws_vpc.main.id
  public_subnet_ids     = [aws_subnet.public_a.id, aws_subnet.public_b.id]
  alb_security_group_id = module.security.alb_security_group_id
  app_port              = var.app_port
}

module "observability" {
  source = "./modules/observability"

  project_name                  = var.project_name
  environment                   = var.environment
  alb_arn_suffix                = module.load_balancer.alb_arn_suffix
  blue_target_group_arn_suffix  = module.load_balancer.blue_target_group_arn_suffix
  green_target_group_arn_suffix = module.load_balancer.green_target_group_arn_suffix
  notification_email            = var.notification_email
}

module "compute" {
  source = "./modules/compute"

  project_name              = var.project_name
  environment               = var.environment
  aws_region                = var.aws_region
  instance_type             = var.instance_type
  desired_capacity          = var.desired_capacity
  min_size                  = var.min_size
  max_size                  = var.max_size
  private_subnet_ids        = [aws_subnet.private_a.id, aws_subnet.private_b.id]
  app_security_group_id     = module.security.app_security_group_id
  ec2_instance_profile_name = module.iam.ec2_instance_profile_name
  blue_target_group_arn     = module.load_balancer.blue_target_group_arn
  green_target_group_arn    = module.load_balancer.green_target_group_arn
  alb_listener_arn          = module.load_balancer.alb_listener_arn
  app_log_group_name        = module.observability.app_log_group_name
}

module "codedeploy" {
  source = "./modules/codedeploy"

  project_name            = var.project_name
  codedeploy_role_arn     = module.iam.codedeploy_role_arn
  autoscaling_group_name  = module.compute.autoscaling_group_name
  alb_listener_arn        = module.load_balancer.alb_listener_arn
  blue_target_group_name  = module.load_balancer.blue_target_group_name
  green_target_group_name = module.load_balancer.green_target_group_name
}

module "codebuild" {
  source = "./modules/codebuild"

  project_name         = var.project_name
  codebuild_role_arn   = module.iam.codebuild_role_arn
  artifact_bucket_name = module.s3.artifact_bucket_name
}

module "codepipeline" {
  source = "./modules/codepipeline"

  project_name                     = var.project_name
  codepipeline_role_arn            = module.iam.codepipeline_role_arn
  artifact_bucket_name             = module.s3.artifact_bucket_name
  github_connection_arn            = var.github_connection_arn
  create_github_connection         = var.create_github_connection
  github_repository                = var.github_repository
  github_branch                    = var.github_branch
  codebuild_project_name           = module.codebuild.codebuild_project_name
  codedeploy_app_name              = module.codedeploy.codedeploy_app_name
  codedeploy_deployment_group_name = module.codedeploy.codedeploy_deployment_group_name
  approval_sns_topic_arn           = module.observability.sns_topic_arn
}

