variable "domain_name" {
  description = "Domain to host DNS for and send email from, such as example.com or dev.example.com."
  type        = string
}

variable "delegated_subdomains" {
  description = "Subdomains with a hosted zone of their own: subdomain label => that zone's nameservers."
  type        = map(list(string))
  default     = {}
}
