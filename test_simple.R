library(mirai)
source("workbench_launcher.R")

# Example 1: Use default settings (1 CPU, 512 MB memory)
daemons(
  n = 2,
  url = host_url(),
  remote = http_config(
    data = workbench_launcher(
      resource_profile = "rstudio",
      cluster = "Kubernetes"
    )
  )
)

# Example 2: Use a named resource profile
# daemons(
#   n = 2,
#   url = host_url(),
#   remote = http_config(
#     data = workbench_launcher(resource_profile = "rstudio")
#   )
# )

# Example 3: Specify custom resources
# daemons(
#   n = 4,
#   url = host_url(),
#   remote = http_config(
#     data = workbench_launcher(
#       job_name = "my_analysis",
#       cpus = 4,
#       memory = 8192  # 8 GB in MB
#     )
#   )
# )

# Check daemon status
cat("Initial daemon status:\n")
print(status())

# Wait for daemons to connect
cat("\nWaiting 15 seconds for daemons to connect...\n")
Sys.sleep(15)

cat("\nDaemon status after waiting:\n")
st <- status()
print(st)
