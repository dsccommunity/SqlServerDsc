# Requirements
- SqlServerDsc-specific guidelines and requirements override general project guidelines and requirements

### Issue tracker

Issues (tickets) are tracked as GitHub issues in repository `dsccommunity/SqlServerDsc`.

- For multiline GitHub Markdown, write the exact text to a temporary file
  with a file-editing tool, then run `gh ... --body-file /absolute/path`
  as a separate command with literal arguments. Verify real line breaks
  with `gh ... view --json body --jq .body` before finishing.
