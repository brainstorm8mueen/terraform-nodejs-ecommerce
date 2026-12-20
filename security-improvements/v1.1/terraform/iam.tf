data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}
resource "aws_iam_role" "v11" {
  name_prefix        = "herox-v11-ec2-"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags = { Name = "herox-v11-ec2-role"
  }
}
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.v11.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
data "aws_iam_policy_document" "parameters" {
  statement {
    sid       = "ReadV11SecretsOnly"
    actions   = ["ssm:GetParameter", "ssm:GetParameters"]
    resources = ["arn:aws:ssm:us-east-1:960346386867:parameter/herox/v11/*"]
  }
}
resource "aws_iam_role_policy" "parameters" {
  name   = "herox-v11-parameters"
  role   = aws_iam_role.v11.id
  policy = data.aws_iam_policy_document.parameters.json
}
resource "aws_iam_instance_profile" "v11" {
  name_prefix = "herox-v11-profile-"
  role        = aws_iam_role.v11.name
}
