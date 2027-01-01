module MacOSBundle

const ROOT = dirname(@__DIR__)

function compile_bundle(bundle, compiler = `juliac`)
    cd(ROOT) do
        run(`$compiler --output-exe element_viewer --bundle $bundle --trim=safe --experimental .`)
    end
    return joinpath(bundle, "bin", "element_viewer")
end

function build()
    Sys.isapple() || error("Run this build on macOS")
    output = joinpath(ROOT, "build", "macos")
    ispath(output) && error("Move the previous bundle out of $output before rebuilding")
    mkpath(dirname(output))
    mktempdir(dirname(output)) do tmp
        bundle = joinpath(tmp, "bundle")
        exe = compile_bundle(bundle)
        cd(tmp) do
            run(`$exe --headless --backend=cpu --frames=5`)
        end
        mv(bundle, output)
    end
    println("Built ", joinpath(output, "bin", "element_viewer"))
end

end

abspath(PROGRAM_FILE) == (@__FILE__) && MacOSBundle.build()
