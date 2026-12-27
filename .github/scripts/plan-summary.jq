# Turns 'terraform show -json tfplan' into a short Markdown list for a public PR comment.
# It names each changed resource and which attributes change, never the values
# (values can include object IDs, and the repo is public).
def changed_attrs: . as $c
  | (($c.before // {}) ) as $b | (($c.after // {})) as $a
  | ([$b | paths(type != "object" and type != "array")] + [$a | paths(type != "object" and type != "array")]
     + [$b | paths(. == [] or . == {})] + [$a | paths(. == [] or . == {})])
  | unique
  | map(. as $p | select(($b | getpath($p)) != ($a | getpath($p)))
        | (map(select(type == "string")) | join(".")) as $name
        | if ($b | getpath($p)) == null then "\($name) added"
          elif ($a | getpath($p)) == null then "\($name) removed"
          else "\($name) changed" end)
  | unique | join(", ");
[.resource_changes[]? | select(.change.actions != ["no-op"])
  | "- `\(.address)`: \(.change.actions | join(", "))"
    + (if .change.actions == ["update"] then " (" + (.change | changed_attrs) + ")" else "" end)] as $changed
| [.resource_changes[]? | select(.previous_address != null)
  | "- moved `\(.previous_address)` to `\(.address)`"] as $moved
| (if ($changed | length) > 0 then "**Changes**\n" + ($changed | join("\n")) + "\n" else "" end)
+ (if ($moved | length) > 0 then "\n**Moved in state**\n" + ($moved | join("\n")) else "" end)
