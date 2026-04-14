data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_security_group" "simulation" {
  name        = "${var.project_name}-simulation-sg"
  description = "Security Group for Simulation Instance"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-simulation-sg"
    Project = var.project_name
  }
}

resource "aws_instance" "simulation" {
  ami           = data.aws_ami.amazon_linux_2023.id
  instance_type = "t3.micro"
  subnet_id     = var.subnet_id
  vpc_security_group_ids = [aws_security_group.simulation.id]
  associate_public_ip_address = true

  user_data = base64encode(<<-EOF
              #!/bin/bash
              yum update -y
              yum install -y bc curl jq

              cat << 'SCRIPT' > /usr/local/bin/simulate_traffic.sh
              #!/bin/bash
              ALB_URL="http://${var.alb_dns_name}"
              
              # Get current time
              hour=$(date +%H)
              minute=$(date +%M)
              day_of_week=$(date +%u)
              
              # Total minutes passed today
              time_in_minutes=$((10#$hour * 60 + 10#$minute))
              
              # Base requests
              base_requests=10

              # Calculate sine wave multiplier based on time of day (24h = 1440 mins)
              # Normalize time to 0-2*pi
              # Shifted to peak at ~midday
              pi="3.14159265359"
              angle=$(echo "scale=6; (($time_in_minutes - 360) / 1440) * 2 * $pi" | bc -l)
              sine_val=$(echo "scale=6; s($angle)" | bc -l)
              
              # Make sure sine multiplier is non-negative and scaled between 1 and 20
              sine_multiplier=$(echo "scale=0; 10 + ($sine_val * 10) / 1" | bc -l)

              # Weekend multiplier
              weekend_multiplier=1
              if [ "$day_of_week" -ge 6 ]; then
                  weekend_multiplier=2
              fi

              requests=$(echo "$base_requests + ($sine_multiplier * $weekend_multiplier)" | bc)

              echo "Generating $requests requests to $ALB_URL"

              for i in $(seq 1 $requests); do
                  curl -s -o /dev/null "$ALB_URL" &
              done

              wait
              SCRIPT

              chmod +x /usr/local/bin/simulate_traffic.sh

              # Add to cron
              echo "* * * * * root /usr/local/bin/simulate_traffic.sh >> /var/log/traffic_simulation.log 2>&1" > /etc/cron.d/simulate_traffic
              chmod 0644 /etc/cron.d/simulate_traffic
              systemctl restart crond
              EOF
  )

  tags = {
    Name    = "${var.project_name}-simulation"
    Project = var.project_name
  }
}
