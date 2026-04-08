#!/usr/bin/env elixir

path = "vendor/deps/ash_state_machine/lib/ash_state_machine.ex"
original = File.read!(path)

type_spec_old = """
    @type t :: %__MODULE__{
            action: atom,
            from: [atom],
            to: [atom],
            __identifier__: any
          }
"""

type_spec_new = """
    @type t :: %__MODULE__{
            action: atom,
            from: [atom],
            to: [atom],
            __identifier__: any,
            __spark_metadata__: any
          }
"""

struct_old = "    defstruct [:action, :from, :to, :__identifier__]\n"
struct_new = "    defstruct [:action, :from, :to, :__identifier__, __spark_metadata__: nil]\n"

patched =
  original
  |> String.replace(type_spec_old, type_spec_new)
  |> String.replace(struct_old, struct_new)

cond do
  patched != original ->
    File.write!(path, patched)
    IO.puts("Patched #{path}")

  String.contains?(original, "__spark_metadata__: nil") ->
    :ok

  true ->
    raise "Unable to patch AshStateMachine.Transition metadata in #{path}"
end
