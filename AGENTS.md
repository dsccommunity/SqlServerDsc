# Requirements
- SqlServerDsc-specific guidelines and requirements override general project guidelines and requirements

### Issue tracker

Issues (tickets) are tracked as GitHub issues in repository `dsccommunity/SqlServerDsc`.

- For multiline GitHub Markdown, write the exact text to a temporary file
  with a file-editing tool, then run `gh ... --body-file /absolute/path`
  as a separate command with literal arguments.
- For an issue body, replace `NUMBER` with the issue number and run
  `gh issue view NUMBER -R dsccommunity/SqlServerDsc --json body --jq .body`.
- For an issue comment, replace `COMMENT_ID` with the number after
  `#issuecomment-` in the posted comment's URL. Run
  `gh api repos/dsccommunity/SqlServerDsc/issues/comments/COMMENT_ID -q .body`.
- Compare the retrieved text with the temporary file. Verify that each
  intended line break starts a new line in the output.
