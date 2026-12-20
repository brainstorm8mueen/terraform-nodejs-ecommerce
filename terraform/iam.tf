data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "herox_ec2" {
  name_prefix        = "herox-ec2-"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Name = "herox-ec2-role"
  }
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.herox_ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "mongodb_parameters" {
  statement {
    sid = "ReadHeroXMongoDBParameters"

    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters"
    ]

    resources = [
      "arn:aws:ssm:us-east-1:960346386867:parameter/herox/ecommerce/*"
    ]
  }
}

resource "aws_iam_role_policy" "mongodb_parameters" {
  name   = "herox-mongodb-parameter-access"
  role   = aws_iam_role.herox_ec2.id
  policy = data.aws_iam_policy_document.mongodb_parameters.json
}

resource "aws_iam_instance_profile" "herox" {
  name_prefix = "herox-instance-profile-"
  role        = aws_iam_role.herox_ec2.name
}
