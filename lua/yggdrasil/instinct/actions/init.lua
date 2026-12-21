--- Chooses hints from the current mode, responsibility and command counts.
local M = {}
M.profiles = { "apprentice", "experienced", "master", "off" }
local modes =
  { v = "visual", V = "visual", ["\22"] = "visual", s = "select", S = "select", ["\19"] = "select" }
local limits = { apprentice = 50, experienced = 8, master = 0, off = 0 }
local hints = {
  visual = { { "y", "Copiar" }, { "d", "Cortar" }, { "BS", "Borrar" }, { "␣ aos", "Codex" } },
  select = {
    { "BS", "Borrar" },
    { "Ctrl-C", "Copiar" },
    { "Ctrl-X", "Cortar" },
    {
      "Ctrl-V",
      "Pegar",
    },
  },
  copied = { { "p", "Pegar después" }, { "P", "Pegar antes" } },
  modified = { { "␣ w", "Guardar" }, { "u", "Deshacer" }, { "␣ gd", "Diff" } },
  symbol = {
    { "F12", "Definición" },
    { "⇧F12", "Referencias" },
    { "K", "Docs" },
    {
      "F2",
      "Renombrar",
    },
  },
  committed = { { "␣ pp", "Preparar PR" }, { "␣ ph", "Historial" } },
  published = { { "␣ pn", "Continuar" }, { "␣ pa", "Quests" } },
  insert = { { "Esc", "Modo normal" }, { "⇧←/→", "Seleccionar" } },
  tree = { { "l", "Vista previa" }, { "h", "Cerrar carpeta" }, { "Enter", "Abrir" } },
  agent = { { "F6", "Borrador" }, { "G", "Ir al final" }, { "i", "Escribir" } },
  terminal = { { "Ctrl-\\ Ctrl-N", "Historial" }, { "F6", "Borrador" } },
  draft = { { "Ctrl-S", "Pegar en agente" }, { "Esc q", "Descartar" } },
  default = { { "␣ pn", "Siguiente paso" }, { "␣ fe", "Árbol" }, { "␣ ␣", "Paleta" } },
  down = { { "10j", "Bajar 10 líneas" } },
  up = { { "10k", "Subir 10 líneas" } },
  word = { { "Esc ciw", "Cambiar palabra" } },
}
local labels = {
  ["Analyze ticket"] = "Analizar",
  ["Record analysis"] = "Registrar análisis",
  ["Record implementation"] = "Registrar cambios",
  ["Verify against plan"] = "Verificar plan",
  ["Review PR"] = "Revisar PR",
  ["Record review"] = "Registrar revisión",
  ["Prepare PR"] = "Preparar PR",
  ["Finish investigation"] = "Cerrar investigación",
  Implement = "Implementar",
  Delegate = "Delegar",
  Commit = "Commit",
  Resume = "Retomar",
}

--- Identifies Vim selections without changing their mode.
---@param mode string
---@return string|nil
function M.selection(mode)
  return modes[mode]
end

--- Uses Campaign's actual first menu item and never promotes a reported result.
---@param quest table
---@return table
function M.quest(quest)
  local rows = { { "␣ pn", labels[quest.step] or "Siguiente paso" }, { "␣ pq", "Archivos" } }
  if quest.stage == "publish" and quest.role == "implementation" then
    table.insert(rows, 1, { "␣ pp", "Preparar PR" })
    rows[2][2] = "Opciones"
  elseif quest.stage == "commit" and quest.role == "implementation" then
    table.insert(rows, 1, { "␣ pc", "Commit" })
    rows[2][2] = "Opciones"
  elseif quest.stage == "verify" or quest.stage == "implement" then
    table.insert(rows, { "␣ gd", "Diff" })
  end
  return rows
end

--- Keeps rare shortcuts first and leaves milestone hints intact.
---@param kind string
---@param options table
---@return table[]
function M.choose(kind, options)
  if options.profile == "off" and not options.manual then
    return {}
  end
  local rows = kind == "quest" and M.quest(options.quest) or hints[kind]
  local output = {}
  local limit = limits[options.profile] or limits.experienced
  for rank, row in ipairs(rows or {}) do
    local uses = options.counts[row[1]] or 0
    local available = not options.available or options.available(row[1])
    if available and (options.manual or options.milestone or uses < limit) then
      output[#output + 1] = { key = row[1], label = row[2], rank = rank, uses = uses }
    end
  end
  if options.profile == "experienced" and not options.manual and not options.milestone then
    table.sort(output, function(a, b)
      if a.uses == b.uses then
        return a.rank < b.rank
      end
      return a.uses < b.uses
    end)
  end
  return output
end

--- Counts only uninterrupted single steps and fires once per run.
---@param previous string|nil
---@param count integer
---@param key string
---@return string|nil, integer, string|nil
function M.steps(previous, count, key)
  if key ~= "j" and key ~= "k" then
    return nil, 0, nil
  end
  local next_count = previous == key and count + 1 or 1
  local kind = key == "j" and "down" or "up"
  return key, next_count, next_count == 10 and kind or nil
end

--- Validates the origin again after a modal or terminal closes.
---@param event table
---@param dir string
---@param branch string
---@param quest? table
---@return string|nil
function M.follow(event, dir, branch, quest)
  if dir ~= event.root or (event.branch and branch ~= event.branch) then
    return
  end
  if event.kind == "quest" then
    if quest and event.id == quest.id and event.rev == quest.rev then
      return "quest"
    end
    return
  end
  if event.kind == "committed" and quest and quest.role ~= "implementation" then
    return "quest"
  end
  return event.kind
end

--- Places a hint in a blank span next to the cursor.
---@param row integer
---@param height integer
---@param width integer
---@param size integer
---@param free fun(row:integer,left:integer):boolean
---@return integer|nil,integer|nil
function M.place(row, height, width, size, free)
  if size > width or size <= 0 then
    return
  end
  local left = width - size
  for distance = 1, 5 do
    for _, y in ipairs({ row + distance, row - distance }) do
      if y >= 0 and y < height and free(y, left) then
        return y, left
      end
    end
  end
end
return M
