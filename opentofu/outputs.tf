output "alb_dns_name" {
  description = "The DNS name of the ALB"
  value       = module.infrastructure.alb_dns_name
}

output "simulation_instance_id" {
  description = "The ID of the simulation instance"
  value       = module.simulation.simulation_instance_id
}

output "dashboard_name" {
  description = "The name of the CloudWatch dashboard"
  value       = module.monitoring.dashboard_name
}
