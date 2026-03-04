local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChangelogData = require(Shared:WaitForChild("ChangelogData"))
local CHANGELOG = ChangelogData.entries

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local changeLogsGui = playerGui:WaitForChild("ChangeLogsGui")

local frame = changeLogsGui:WaitForChild("Frame")
local scrollingFrame = frame:WaitForChild("ScrollingFrame")
local titleLabel = scrollingFrame:WaitForChild("Tittle")
local textLabel = scrollingFrame:WaitForChild("Text")
local changeButton = frame:WaitForChild("ChangeButton")
local versionLabel = frame:WaitForChild("Version")

local function makeBulletList(items: { string }): string
	local lines = table.create(#items)
	for index, item in ipairs(items) do
		lines[index] = "- " .. item
	end
	return table.concat(lines, "\n")
end

local function refreshScroll()
	scrollingFrame.CanvasSize = UDim2.new(0, 0, 0, textLabel.TextBounds.Y + 30)
end

local currentVersionIndex = 1

local function renderCurrentVersion()
	local data = CHANGELOG[currentVersionIndex]
	if not data then
		versionLabel.Text = "Sin versiones"
		titleLabel.Text = "No hay changelog"
		textLabel.Text = "Genera el changelog con scripts/generate-changelog.ps1"
		task.defer(refreshScroll)
		return
	end

	versionLabel.Text = data.version
	titleLabel.Text = data.title or ("Cambios " .. data.version)
	textLabel.Text = makeBulletList(data.changes)

	task.defer(refreshScroll)
end

changeButton.MouseButton1Click:Connect(function()
	currentVersionIndex += 1
	if currentVersionIndex > #CHANGELOG then
		currentVersionIndex = 1
	end
	renderCurrentVersion()
end)

renderCurrentVersion()
