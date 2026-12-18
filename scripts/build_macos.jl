module MacOSBundle

const ROOT = dirname(@__DIR__)

# Keep the system-library preference out of the desktop project.
function compile_bundle(bundle, compiler = `juliac`)
    mktempdir() do project
        for item in ("Project.toml", "Manifest.toml", "src")
            cp(joinpath(ROOT, item), joinpath(project, item))
        end
        write(joinpath(project, "LocalPreferences.toml"), "[Strata]\nlib_source = \"system\"\n")
        cd(project) do
            run(`$compiler --output-exe element_viewer --bundle $bundle --trim=safe --experimental .`)
        end
    end
    return joinpath(bundle, "bin", "element_viewer")
end

module Packaging
const scripts = joinpath(dirname(dirname(Base.find_package("Strata"))), "scripts")
if isfile(joinpath(scripts, "StrataBuild.jl"))
    include(joinpath(scripts, "StrataBuild.jl"))
    stage(root, bundle) = StrataBuild.bundle_native_dependencies!(bundle; project = root)
else
    # Strata v1.2.0 predates the public build helper.
    include(joinpath(scripts, "trim_build_helper.jl"))
    stage(root, bundle) = _macos_ensure_trim_dylibs!(root, bundle)
end
end

function build()
    Sys.isapple() || error("Run this build on macOS")
    output = joinpath(ROOT, "build", "macos")
    ispath(output) && error("Move the previous bundle out of $output before rebuilding")
    mkpath(dirname(output))
    mktempdir(dirname(output)) do tmp
        bundle = joinpath(tmp, "bundle")
        exe = compile_bundle(bundle)
        Packaging.stage(ROOT, bundle)
        cd(tmp) do
            run(`$exe --headless --backend=cpu --frames=5`)
        end
        mv(bundle, output)
    end
    println("Built ", joinpath(output, "bin", "element_viewer"))
end

end

abspath(PROGRAM_FILE) == (@__FILE__) && MacOSBundle.build()
