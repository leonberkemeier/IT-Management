resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-Dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            [
              "AWS/ApplicationELB",
              "RequestCount",
              "LoadBalancer",
              var.alb_arn_suffix
            ]
          ]
          period = 60
          stat   = "Sum"
          region = var.region
          title  = "ALB RequestCount (Sum/Min)"
          view   = "timeSeries"
          stacked = false
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            [
              "AWS/EC2",
              "CPUUtilization",
              "AutoScalingGroupName",
              var.asg_name
            ]
          ]
          period = 60
          stat   = "Average"
          region = var.region
          title  = "ASG CPUUtilization (Avg/Min)"
          view   = "timeSeries"
          stacked = false
        }
      }
    ]
  })
}
