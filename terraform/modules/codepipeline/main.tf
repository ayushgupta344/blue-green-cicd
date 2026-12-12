resource "aws_codeconnections_connection" "github" {
  count         = var.create_github_connection ? 1 : 0
  name          = "${var.project_name}-GitHub"
  provider_type = "GitHub"
}

locals {
  effective_connection_arn = var.create_github_connection ? aws_codeconnections_connection.github[0].arn : var.github_connection_arn
}

resource "aws_codepipeline" "main" {
  name          = "${var.project_name}-pipeline"
  role_arn      = var.codepipeline_role_arn
  pipeline_type = "V2"

  artifact_store {
    location = var.artifact_bucket_name
    type     = "S3"
  }

  stage {
    name = "Source"

    action {
      name             = "GitHub_Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["SourceArtifact"]

      configuration = {
        ConnectionArn        = local.effective_connection_arn
        FullRepositoryId     = var.github_repository
        BranchName           = var.github_branch
        OutputArtifactFormat = "CODE_ZIP"
        DetectChanges        = "true"
      }
    }
  }

  stage {
    name = "Build"

    action {
      name             = "Build_And_Test"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["SourceArtifact"]
      output_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = var.codebuild_project_name
      }
    }
  }

  stage {
    name = "Approval"

    action {
      name     = "Approve_Production_Release"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = {
        NotificationArn = var.approval_sns_topic_arn
        CustomData      = "Verify CodeBuild unit tests passed and inspect the S3 release artifact in ${var.artifact_bucket_name} before approving production Blue/Green deployment (${var.codedeploy_deployment_group_name}). Expected change: CodeDeploy provisions a replacement EC2 Auto Scaling fleet, verifies /health HTTP 200, and switches ALB traffic."
      }
    }
  }

  stage {
    name = "Deploy"

    action {
      name            = "BlueGreen_Deploy"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "CodeDeploy"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        ApplicationName     = var.codedeploy_app_name
        DeploymentGroupName = var.codedeploy_deployment_group_name
      }
    }
  }
}
