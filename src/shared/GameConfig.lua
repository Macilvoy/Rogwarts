return {
	Movement = {ForwardSpeed = 16, SideSpeed = 25, MaxSideOffset = 14},
	Army = {StartingFollowers = 2, Limit = 250},
	Combat = {DamagePerWizard = 6, AttackInterval = 0.20, ProjectileSpeed = 138, ProjectileRange = 86},
	Progression = {LevelLength = 900, LevelCompletionCoins = 200, EnemyDefeatCoins = 12},
	Upgrades = {
		Damage = {name="Wand power", base=150, growth=1.32, cap=50},
		Rate = {name="Casting speed", base=125, growth=1.38, cap=20},
		Revenue = {name="Gold per kill", base=100, growth=1.30, cap=40},
		Army = {name="Starting mages", base=1, growth=1.35, cap=12},
	},
}
