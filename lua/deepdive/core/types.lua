--- Domain types (LuaLS annotations only), named after the glossary in CONTEXT.md.

---@class deepdive.Anchor
---@field repo string
---@field path string relative to the repo root
---@field start_line integer
---@field end_line integer
---@field symbol? string
---@field snippet string

---@class deepdive.Step
---@field id string
---@field title string
---@field summary string
---@field group string
---@field kind 'action'|'decision'|'boundary'
---@field condition? string
---@field anchor? deepdive.Anchor
---@field parent? string Composite step id; nil at the root

---@class deepdive.FlowEdge
---@field from string
---@field to string
---@field shape string Data shape id or inline type
---@field when? string

---@class deepdive.DataShapeField
---@field name string
---@field type string
---@field note? string

---@class deepdive.DataShape
---@field id string
---@field name string
---@field fields deepdive.DataShapeField[]
---@field anchor? deepdive.Anchor

---@class deepdive.EntryPoint
---@field path string relative to the repo root
---@field start_line integer
---@field end_line integer

---@class deepdive.Repo
---@field id string
---@field path string absolute local path
---@field remote? string

---@class deepdive.DiveMeta
---@field schema_version integer
---@field id string
---@field name string display name
---@field feature_description string
---@field entry_point? deepdive.EntryPoint
---@field repos deepdive.Repo[]
---@field machine deepdive.DiveState
---@field created_at integer unix seconds

---@class deepdive.AgentRequest
---@field role string enums.role
---@field prompt string
---@field schema table
---@field cwd string
---@field add_dirs string[]
---@field model? string

---@class deepdive.AgentResult
---@field session_id? string
---@field structured? table
---@field text? string
---@field usage? table
---@field err? deepdive.Err

return {}
