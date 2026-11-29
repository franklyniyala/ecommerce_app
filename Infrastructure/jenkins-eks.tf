
data "aws_iam_user" "jenkins_deployer" {
  user_name = "jenkins-ecr-pusher"
}


resource "aws_iam_policy" "jenkins_eks_describe" {
  name        = "JenkinsEKSDescribePolicy"
  description = "Allow Jenkins to describe the ecommerce EKS cluster"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster"
        ]
        Resource = aws_eks_cluster.ecommerce_eks.arn
      }
    ]
  })
}


resource "aws_iam_user_policy_attachment" "jenkins_eks_describe" {
  user       = data.aws_iam_user.jenkins_deployer.user_name
  policy_arn = aws_iam_policy.jenkins_eks_describe.arn
}

# Register Jenkins as an authorized EKS identity
resource "aws_eks_access_entry" "jenkins_deployer" {
  cluster_name  = aws_eks_cluster.ecommerce_eks.name
  principal_arn = data.aws_iam_user.jenkins_deployer.arn
  type          = "STANDARD"
}

# Allow Jenkins to manage application resources in ecommerce namespace
resource "aws_eks_access_policy_association" "jenkins_deployer" {
  cluster_name  = aws_eks_cluster.ecommerce_eks.name
  principal_arn = data.aws_iam_user.jenkins_deployer.arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type       = "namespace"
    namespaces = ["ecommerce"]
  }
}