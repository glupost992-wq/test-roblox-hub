local GuiOcclude = (function()
    local provider = nil
    local rects = {}
    local nRects = 0
    local tbCache = setmetatable({}, { __mode = "k" })
    local function readTB(o) return o.TextBounds end

    local function clipLineRect(x1, y1, x2, y2, l, t, r, b)
        local dx, dy = x2 - x1, y2 - y1
        local t0, t1 = 0, 1
        local p, q, u

        p, q = -dx, x1 - l
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = dx, r - x1
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = -dy, y1 - t
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = dy, b - y1
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        if t0 >= t1 - 1e-4 then return true, x1, y1, x2, y2 end
        if t0 <= 0 and t1 >= 1 then
            return false, 0, 0, 0, 0
        elseif t0 <= 0 then
            x1, y1 = x1 + dx * t1, y1 + dy * t1
        elseif t1 >= 1 then
            x2, y2 = x1 + dx * t0, y1 + dy * t0
        else
            if t0 >= (1 - t1) then
                x2, y2 = x1 + dx * t0, y1 + dy * t0
            else
                x1, y1 = x1 + dx * t1, y1 + dy * t1
            end
        end
        local ndx, ndy = x2 - x1, y2 - y1
        if (ndx * ndx + ndy * ndy) < 2.25 then
            return false, 0, 0, 0, 0
        end
        return true, x1, y1, x2, y2
    end

    local function rectHit(l, t, r, b)
        for i = 1, nRects do
            local rc = rects[i]
            if l < rc.r and r > rc.l and t < rc.b and b > rc.t then
                return true
            end
        end
        return false
    end

    local function clipSeg(x1, y1, x2, y2)
        local vis
        for i = 1, nRects do
            local rc = rects[i]
            vis, x1, y1, x2, y2 = clipLineRect(x1, y1, x2, y2, rc.l, rc.t, rc.r, rc.b)
            if not vis then return false, 0, 0, 0, 0 end
        end
        return true, x1, y1, x2, y2
    end

    local M = {}
    function M.setProvider(fn)
        provider = fn
    end
    function M.beginFrame()
        if provider then
            provider(rects)
            nRects = #rects
        else
            nRects = 0
        end
    end
    function M.rectHit(l, t, r, b)
        if nRects == 0 then return false end
        return rectHit(l, t, r, b)
    end
    function M.setLine(o, p1, p2, col, thick, alpha)
        if nRects > 0 then
            local ok, x1, y1, x2, y2 = clipSeg(p1.X, p1.Y, p2.X, p2.Y)
            if not ok then
                o.Visible = false
                return false
            end
            o.From = (x1 == p1.X and y1 == p1.Y) and p1 or v2(x1, y1)
            o.To = (x2 == p2.X and y2 == p2.Y) and p2 or v2(x2, y2)
        else
            o.From, o.To = p1, p2
        end
        o.Color, o.Thickness, o.Transparency, o.Visible = col, thick, alpha, true
        return true
    end
    function M.setLineXY(o, x1, y1, x2, y2, col, thick, alpha)
        if nRects > 0 then
            local ok
            ok, x1, y1, x2, y2 = clipSeg(x1, y1, x2, y2)
            if not ok then
                o.Visible = false
                return false
            end
        end
        o.From, o.To = v2(x1, y1), v2(x2, y2)
        o.Color, o.Thickness, o.Transparency, o.Visible = col, thick, alpha, true
        return true
    end
    function M.setSquare(o, x, y, w, h, col, alpha, filled, thick)
        if nRects > 0 and rectHit(x, y, x + w, y + h) then
            o.Visible = false
            return false
        end
        o.Position, o.Size = v2(x, y), v2(w, h)
        o.Filled = (filled ~= false)
        if thick ~= nil and not o.Filled then o.Thickness = thick end
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setCircle(o, pos, rad, sides, filled, col, alpha, thick)
        if nRects > 0 and rectHit(pos.X - rad, pos.Y - rad, pos.X + rad, pos.Y + rad) then
            o.Visible = false
            return false
        end
        o.Position, o.Radius, o.NumSides, o.Filled = pos, rad, sides, (filled ~= false)
        if thick ~= nil then o.Thickness = thick end
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setTriangle(o, pA, pB, pC, col, alpha, filled)
        if nRects > 0 and rectHit(min(pA.X, pB.X, pC.X), min(pA.Y, pB.Y, pC.Y), max(pA.X, pB.X, pC.X), max(pA.Y, pB.Y, pC.Y)) then
            o.Visible = false
            return false
        end
        o.PointA, o.PointB, o.PointC = pA, pB, pC
        o.Filled = (filled ~= false)
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setText(o, pos, text, sz, font, col, alpha, outline, center)
        local isCenter = (center ~= false)
        if o.Size ~= sz then o.Size = sz end
        if o.Font ~= font then o.Font = font end
        if o.Center ~= isCenter then o.Center = isCenter end
        local wantOut = (outline ~= false)
        if o.Outline ~= wantOut then o.Outline = wantOut end
        if o.Text ~= text then o.Text = text end
        if nRects > 0 then
            local rec = tbCache[o]
            local bw, bh
            if rec and rec.t == text and rec.s == sz and rec.f == font and rec.bw > 0 then
                bw, bh = rec.bw, rec.bh
            else
                local okB, tb = pcall(readTB, o)
                if okB and tb and tb.X > 0 and tb.Y > 0 then
                    bw, bh = tb.X, tb.Y
                    if not rec then
                        rec = {}
                        tbCache[o] = rec
                    end
                    rec.t, rec.s, rec.f, rec.bw, rec.bh = text, sz, font, bw, bh
                else
                    local nChars = select(2, text:gsub("[^\128-\191]", ""))
                    bw, bh = max(14, nChars * sz * 0.56), sz + 4
                end
            end
            local l = isCenter and (pos.X - bw * 0.5) or pos.X
            if rectHit(l - 2, pos.Y - 3, l + bw + 2, pos.Y + bh + 3) then
                o.Visible = false
                return false
            end
        end
        o.Color, o.Transparency, o.Position, o.Visible = col, alpha, pos, true
        return true
    end
    return M
end)()

