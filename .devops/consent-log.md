# Consent log

One line per decision. Written by consent.py.

- 2026-12-18T13:07:59+00:00 permission write_local_files: granted (.devops/, Dockerfile, .dockerignore, infra/terraform/**, .github/workflows/** (no app code changes))
- 2026-12-18T13:08:40+00:00 skill devops-skills:terraform-generator: approved (approved by user; not installed yet (needs C))
- 2026-12-18T13:08:40+00:00 skill devops-skills:dockerfile-validator: approved (approved by user; not installed yet (needs C))
- 2026-12-18T13:08:41+00:00 skill azure:azure-prepare: approved (approved by user; not installed yet (needs C))
- 2026-12-18T13:08:41+00:00 skill devops-skills:dockerfile-generator: declined (declined by user; internal specialist used)
- 2026-12-18T13:08:41+00:00 skill devops-skills:github-actions-generator: declined (declined by user; internal specialist used)
- 2026-12-18T13:08:41+00:00 skill devops-skills:github-actions-validator: declined (declined by user; internal specialist used)
- 2026-12-18T13:08:41+00:00 skill azure:azure-validate: declined (declined by user; internal specialist used)
- 2026-12-18T13:09:03+00:00 skill devops-skills:terraform-generator: unavailable (approved by user, but not installed; user chose not to install (C not granted); internal specialist used)
- 2026-12-18T13:09:03+00:00 skill devops-skills:dockerfile-validator: unavailable (approved by user, but not installed; user chose not to install (C not granted); internal specialist used)
- 2026-12-18T13:09:03+00:00 skill azure:azure-prepare: unavailable (approved by user, but not installed; user chose not to install (C not granted); internal specialist used)
- 2026-12-18T13:22:02+00:00 permission install_dependencies: granted (terraform validate only: hashicorp/terraform:1.17.3 docker image + azurerm/random provider download, run in a throwaway container on a scratch copy)
