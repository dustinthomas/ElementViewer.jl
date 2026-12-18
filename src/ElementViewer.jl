# Adapted from Strata.jl v1.2.0 for the standalone repository layout.
# Strata Periodic Table Element Viewer.
#
# Launch with:
#     julia --project=. -m ElementViewer [--backend=cpu] [--headless] [--frames=N]
module ElementViewer

using Strata

# The app source stays in its own file so the web build (web/src/ElementViewerWeb.jl)
# can keep including it directly.
include("element_viewer_app.jl")

function (@main)(args::Vector{String})::Cint
    app = ElementViewerState()
    cfg = AppConfig(
        title = "Strata — Periodic Table Element Viewer",
        width = 1440,
        height = 900,
        vsync = true,
        idle_wait = false,
        backend = BACKEND_GL,
        frames = 20,
    )
    return run_app!(app, build_element_viewer_frame!; step_fn = step_element_viewer!, config = cfg, args = args)
end

end # module ElementViewer
