# Retrieve the EKS cluster's OIDC issuer certificate
data "tls_certificate" "eks_oidc" {
  url = aws_eks_cluster.ecommerce_eks.identity[0].oidc[0].issuer
}

# Register the EKS OIDC issuer with AWS IAM
resource "aws_iam_openid_connect_provider" "eks_oidc" {
  url = aws_eks_cluster.ecommerce_eks.identity[0].oidc[0].issuer

  client_id_list = [
    "sts.amazonaws.com"
  ]

 thumbprint_list = [
  data.tls_certificate.eks_oidc.certificates[
    length(data.tls_certificate.eks_oidc.certificates) - 1
  ].sha1_fingerprint
]

  tags = {
    Name = "ecommerce-eks-oidc"
  }
}