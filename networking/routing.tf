# Cost-minimal baseline: no NAT Gateway, public IP, or custom routes.
# Azure system routes do not provide general internet egress without an outbound method.
# Subnets remain private (default_outbound_access_enabled = false).
