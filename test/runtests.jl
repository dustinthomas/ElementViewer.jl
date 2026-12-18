# Adapted from the Element Viewer tests in Strata.jl test/test_gallery.jl.
using Test
using Strata
using ElementViewer

const _TestElementViewer = ElementViewer

@testset "ElementViewer physics, interaction & 0 B/frame" begin
    @test length(_TestElementViewer.ELEMENT_TABLE) == 118
    @test [e.number for e in _TestElementViewer.ELEMENT_TABLE] == Int32.(1:118)

    # Grid uniqueness, f-block rows, and no element on placeholder slots (3,6) / (3,7)
    coords = Set{Tuple{Int32, Int32}}()
    for e in _TestElementViewer.ELEMENT_TABLE
        @test 1 <= e.column <= 18
        @test 1 <= e.row <= 9
        @test !((e.column == Int32(3) && e.row == Int32(6)) || (e.column == Int32(3) && e.row == Int32(7)))
        if 57 <= e.number <= 71
            @test e.row == Int32(8)
            @test 4 <= e.column <= 18
        elseif 89 <= e.number <= 103
            @test e.row == Int32(9)
            @test 4 <= e.column <= 18
        end
        push!(coords, (e.column, e.row))
    end
    @test length(coords) == 118

    st = _TestElementViewer.ElementViewerState()
    @test sum(st.counts) == Int32(118)

    # Room temperature (298.15 K): Br (35), Hg (80) liquid; Fe (26), Ga (31), Cs (55), W (74), La (57), U (92), Og (118) solid; H (1), He (2), N (7), Rn (86) gas
    @test st.phases[35]  == _TestElementViewer.PHASE_LIQUID
    @test st.phases[80]  == _TestElementViewer.PHASE_LIQUID
    @test st.phases[26]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[31]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[55]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[74]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[57]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[92]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[118] == _TestElementViewer.PHASE_SOLID
    @test st.phases[1]   == _TestElementViewer.PHASE_GAS
    @test st.phases[2]   == _TestElementViewer.PHASE_GAS
    @test st.phases[7]   == _TestElementViewer.PHASE_GAS
    @test st.phases[86]  == _TestElementViewer.PHASE_GAS

    # 300 K: Hg (80), Br (35) liquid
    _TestElementViewer.ev_set_temperature!(st, 300.0)
    @test st.phases[80] == _TestElementViewer.PHASE_LIQUID
    @test st.phases[35] == _TestElementViewer.PHASE_LIQUID
    @test sum(st.counts) == Int32(118)

    # ~302 K: Cs (55) melts -> Liquid, Ga (31) still Solid
    _TestElementViewer.ev_set_temperature!(st, 302.0)
    @test st.phases[55] == _TestElementViewer.PHASE_LIQUID
    @test st.phases[31] == _TestElementViewer.PHASE_SOLID

    # ~310 K: Ga (31) melts -> Liquid
    _TestElementViewer.ev_set_temperature!(st, 310.0)
    @test st.phases[31] == _TestElementViewer.PHASE_LIQUID

    # 77.36 K: N2 is at its boiling point (kelvin >= boil_k -> Gas), Ar (18) is Solid
    _TestElementViewer.ev_set_temperature!(st, 77.36)
    @test st.phases[7]  == _TestElementViewer.PHASE_GAS
    @test st.phases[18] == _TestElementViewer.PHASE_SOLID
    @test sum(st.counts) == Int32(118)

    # 2.0 K: He (2) has no solid at 1 atm -> Liquid
    _TestElementViewer.ev_set_temperature!(st, 2.0)
    @test st.phases[2] == _TestElementViewer.PHASE_LIQUID

    # 1811 K: Iron melts -> Liquid, Carbon (6) -> Solid, U (92) -> Liquid
    _TestElementViewer.ev_set_temperature!(st, 1811.0)
    @test st.phases[26] == _TestElementViewer.PHASE_LIQUID
    @test st.phases[6]  == _TestElementViewer.PHASE_SOLID
    @test st.phases[92] == _TestElementViewer.PHASE_LIQUID
    @test sum(st.counts) == Int32(118)

    # 3000 K: Tungsten (74) -> Solid
    _TestElementViewer.ev_set_temperature!(st, 3000.0)
    @test st.phases[74] == _TestElementViewer.PHASE_SOLID

    # Fr (87) & Og (118) sane deterministic behavior + NaN/Inf safety across all 118 elements
    _TestElementViewer.ev_set_temperature!(st, 400.0)
    @test st.phases[87]  == _TestElementViewer.PHASE_LIQUID
    @test st.phases[118] == _TestElementViewer.PHASE_LIQUID
    _TestElementViewer.ev_set_temperature!(st, 1000.0)
    @test st.phases[87]  == _TestElementViewer.PHASE_GAS
    @test st.phases[118] == _TestElementViewer.PHASE_GAS
    for el in _TestElementViewer.ELEMENT_TABLE
        for tk in (0.0, 298.15, 5772.0, 30_000.0, NaN, Inf)
            frac = _TestElementViewer.ev_ionized_fraction(el, tk)
            @test isfinite(frac) && 0.0 <= frac <= 1.0
            ph = _TestElementViewer.ev_phase_at(el, tk)
            @test ph in (_TestElementViewer.PHASE_SOLID, _TestElementViewer.PHASE_LIQUID,
                         _TestElementViewer.PHASE_GAS, _TestElementViewer.PHASE_PLASMA)
        end
    end

    # 25,000 K: Hydrogen, Uranium, Oganesson -> Plasma
    _TestElementViewer.ev_set_temperature!(st, 25_000.0)
    @test st.phases[1]   == _TestElementViewer.PHASE_PLASMA
    @test st.phases[92]  == _TestElementViewer.PHASE_PLASMA
    @test st.phases[118] == _TestElementViewer.PHASE_PLASMA
    @test sum(st.counts) == Int32(118)

    # Keyboard controls
    inp = InputState()
    ui = UIContext(empty_sdf_atlas(), inp)
    list = DrawList(16384)
    wf, hf = 960.0f0, 540.0f0

    _TestElementViewer.ev_set_temperature!(st, 500.0)
    inp.last_key = KEY_RIGHT
    _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, wf, hf)
    @test st.temperature == 525.0

    inp.last_key = KEY_LEFT
    _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, wf, hf)
    @test st.temperature == 500.0

    inp.last_key = KEY_SPACE
    _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, wf, hf)
    @test st.paused == true
    inp.last_key = KEY_SPACE
    _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, wf, hf)
    @test st.paused == false
    inp.last_key = Int32(0)

    # Mouse click on Iron (26), f-block (57, 71, 89, 92, 103), and Og (118)
    for z_hit in (26, 35, 57, 71, 89, 92, 103, 118)
        tx, ty = _TestElementViewer.ev_tile_center(wf, hf, z_hit)
        inp.mouse_x = tx; inp.mouse_y = ty; inp.mouse_clicked = true
        _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, wf, hf)
        inp.mouse_clicked = false
        @test st.selected == Int32(z_hit)
    end

    # Square tile property, non-overlap, in-bounds, and hit-testing across window sizes
    b_fe = _TestElementViewer.ev_tile_bounds(Int32(8), Int32(4))
    @test 0.95f0 <= (b_fe.w / b_fe.h) <= 1.05f0
    for (ww, wh) in ((1920.0f0, 1200.0f0), (1280.0f0, 800.0f0), (960.0f0, 540.0f0), (800.0f0, 1000.0f0))
        sc_v, l_v, t_v = _TestElementViewer.ev_viewport(ww, wh)
        @test sc_v ≈ min(ww / _TestElementViewer.EV_VIEW_W, wh / _TestElementViewer.EV_VIEW_H)
        @test l_v >= 0.0f0 && t_v >= 0.0f0

        rects = [_TestElementViewer.ev_tile_rect(ww, wh, idx) for idx in 1:118]
        for r in rects
            @test 0.95f0 <= (r.w / r.h) <= 1.05f0
            @test r.x >= -1.0f-3 && r.y >= -1.0f-3
            @test r.x + r.w <= ww + 1.0f-3 && r.y + r.h <= wh + 1.0f-3
        end
        all_boxes = vcat(
            rects,
            [
                _TestElementViewer.ev_tile_screen_rect(ww, wh, Int32(3), Int32(6)),
                _TestElementViewer.ev_tile_screen_rect(ww, wh, Int32(3), Int32(7)),
            ],
        )
        for i in 1:length(all_boxes), j in (i + 1):length(all_boxes)
            a = all_boxes[i]; b = all_boxes[j]
            ox = min(a.x + a.w, b.x + b.w) - max(a.x, b.x)
            oy = min(a.y + a.h, b.y + b.h) - max(a.y, b.y)
            @test !(ox > 1.0f-3 && oy > 1.0f-3)
        end

        for z_chk in (35, 92, 118)
            cx_v, cy_v = _TestElementViewer.ev_tile_center(ww, wh, z_chk)
            inp.mouse_x = cx_v; inp.mouse_y = cy_v; inp.mouse_clicked = true
            _TestElementViewer.step_element_viewer!(st, inp, 0.016f0, ww, wh)
            inp.mouse_clicked = false
            @test st.selected == Int32(z_chk)
        end
    end

    # Steady-state 0 B/frame check
    function _step_and_build!(l, s, u, w, h)
        _TestElementViewer.step_element_viewer!(s, u.input, 0.016f0, w, h)
        _TestElementViewer.build_element_viewer_frame!(l, s, u, w, h)
        return Int(l.count)
    end
    for _ in 1:3
        _step_and_build!(list, st, ui, wf, hf)
    end
    cnt = _step_and_build!(list, st, ui, wf, hf)
    @test cnt > 100
    allocs = @allocated _step_and_build!(list, st, ui, wf, hf)
    @test allocs == 0
end
