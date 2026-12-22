# Platform tooling

Shared Verdant Kernel tooling that product repositories reuse. GCP infrastructure is the first capability; templates, CLIs, and other tooling belong here as they appear.

## Language

**Platform tooling**:
Reusable infrastructure, templates, and CLIs that Verdant Kernel product repositories share.
_Avoid_: platform-engineering (as a product name), DevOps kit, shared scripts

**Repo media**:
A file for a pull request, issue, or documentation page that lives outside git so the repository stays free of binaries.
_Avoid_: asset, attachment, screenshot, blob

**Media object key**:
The path of one piece of **repo media**, shaped as `<repo>/<context>/<YYYYMMDD-HHMMSS>-<filename>`. The middle segment names the pull request, issue, or document the file belongs to.
_Avoid_: filename, object path, blob path
