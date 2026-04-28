#' Create a Workbench Job Launcher for mirai
#'
#' @param rscript Path to Rscript executable (default: "Rscript")
#' @param job_name Base name for launched jobs (default: "mirai_job")
#' @param resource_profile Named resource profile ("rstudio", "positron", etc.) or NULL for custom
#' @param cpus Number of CPUs for custom resources (ignored if resource_profile is set)
#' @param memory Memory in MB for custom resources (ignored if resource_profile is set)
#'
#' @return A function suitable for http_config(data = ...)
workbench_launcher <- function(
  rscript = "Rscript",
  job_name = "mirai_job",
  resource_profile = NULL,
  cpus = 1,
  memory = 512
) {
  function() {
    requireNamespace("secretbase", quietly = TRUE)

    url <- Sys.getenv("RS_SERVER_ADDRESS")
    cookie <- Sys.getenv("RS_SESSION_RPC_COOKIE")

    # Discover cluster info
    envs <- nanonext::ncurl(
      file.path(url, "api", "get_compute_envs"),
      headers = c(
        Cookie = cookie,
        `X-RS-Session-Server-RPC-Cookie` = cookie
      )
    )
    stopifnot(envs[["status"]] == 200L)
    cluster <- secretbase::jsondec(envs[["data"]])[["result"]][["clusters"]][[1L]]

    # Validate resource profile if specified
    if (!is.null(resource_profile)) {
      available_profiles <- cluster[["resourceProfiles"]]
      if (is.null(available_profiles) || length(available_profiles) == 0L) {
        stop("No resource profiles available in cluster '", cluster[["name"]], "'")
      }
      profile_names <- vapply(available_profiles, `[[`, character(1), "name")
      if (!resource_profile %in% profile_names) {
        stop(
          "Resource profile '", resource_profile, "' not found. ",
          "Available profiles: ", paste(profile_names, collapse = ", ")
        )
      }
    }

    # Propagate library paths - /home is mounted as shared storage across pods
    lp <- sprintf(
      ".libPaths(c(%s))",
      paste(sprintf("\"%s\"", .libPaths()), collapse = ",")
    )

    # Build the job spec
    job <- list(
      cluster = cluster[["name"]],
      container = list(image = cluster[["defaultImage"]]),
      # Add either profile or custom resources
      if (!is.null(resource_profile)) {
        resourceProfile <- resource_profile
      } else {
        resources <- list(cpus = cpus, memory = memory)
      },
      name = paste0(
        job_name,
        "_",
        format(Sys.time(), "%Y%m%d_%H%M%S"),
        "_",
        sample.int(9999, 1)
      ),
      exe = rscript,
      args = c("-e", sprintf("{%s;%%s}", lp))
    )

    json <- list(method = "launch_job", kwparams = list(job = job))
    secretbase::jsonenc(json)
  }
}
