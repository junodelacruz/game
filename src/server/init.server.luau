--!strict
local StarterCharacterCheck = require(script.Character.StarterCharacterCheck)

StarterCharacterCheck.start()

local DataService = require(script.Data.DataService)

DataService.start()

local SwordService = require(script.Sword.SwordService)

SwordService.start()

local CombatModeService = require(script.CombatMode.CombatModeService)

CombatModeService.start()

local DodgeService = require(script.Dodge.DodgeService)

DodgeService.start()

local AttackService = require(script.Attack.AttackService)

AttackService.start()

local GuardService = require(script.Guard.GuardService)

GuardService.start()

local PlayerHealthService = require(script.PlayerHealth.PlayerHealthService)

PlayerHealthService.start()

local EnemyService = require(script.Enemy.EnemyService)

EnemyService.start()

local FinisherService = require(script.Finisher.FinisherService)

FinisherService.start()
