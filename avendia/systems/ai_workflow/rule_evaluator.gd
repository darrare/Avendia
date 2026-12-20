class_name RuleEvaluator
extends RefCounted
## Picks what the character does next: the first enabled rule whose conditions
## all pass wins, so rule order is priority.


## Returns the winning rule, or null when nothing matches (the character idles).
static func evaluate(workflow: AutoWorkflow, ctx: AutoContext) -> AutoRule:
	for rule: AutoRule in workflow.rules:
		if rule.matches(ctx):
			return rule
	return null
