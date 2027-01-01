import Foundation

// 花色、花纹与五官着色（移植自原版 Fur.cs）
extension Cat {
    static func rgb(_ c: Int) -> UInt32 { 0xff000000 | UInt32(c) }

    static func blend(_ a: UInt32, _ b: UInt32, _ f: Double) -> UInt32 {
        let w = f <= 0 ? 0 : f >= 1 ? 255 : Int(255 * f + 0.5)
        let iw = 255 - w
        let r = ((Int((a >> 16) & 255) * iw + Int((b >> 16) & 255) * w + 127) / 255)
        let g = ((Int((a >> 8) & 255) * iw + Int((b >> 8) & 255) * w + 127) / 255)
        let v = ((Int(a & 255) * iw + Int(b & 255) * w + 127) / 255)
        return 0xff000000 | (UInt32(r) << 16) | (UInt32(g) << 8) | UInt32(v)
    }

    static let siamese = 6, cow = 7, ragdoll = 8, blue = 9, golden = 10, silver = 11
    static let furs: [Int] = [0x181622, 0xff9d49, 0xfffdf8, 0xfff1d8, 0xc8cfd8, 0xc0906b, 0xf5dfc0, 0xfffdf9, 0xfffaf2, 0x768296, 0xffdfb0, 0xf7f9fc]
    static let marks: [Int] = [0x050505, 0xc15b27, 0x868a94, 0x322b37, 0x424855, 0x4d3027, 0x422d32, 0x221f2b, 0x6a4a3b, 0x525d70, 0x9e602e, 0x757f90]
    static let irises: [Int] = [0xffcc53, 0xffedaf, 0x55c8c5, 0xe6ba50, 0xc1df74, 0xcfde78, 0x5dcafa, 0x88df74, 0x48b0fa, 0xf5a638, 0x5ad67c, 0x50d68a]
    static let rims: [Int] = [0x3d364b, 0xb4520f, 0x716f78, 0x844b32, 0x384354, 0x55301f, 0x825f55, 0x4f4b5c, 0x8a6d5e, 0x465062, 0x8c5b34, 0x667082]

    func palette() {
        if isDog { paletteDog(); return }
        noseColor = Cat.rgb(coat == 0 || coat == Cat.siamese ? 0xfca6a1 : (coat == Cat.cow || coat == Cat.ragdoll) ? 0xf29098 : coat == Cat.blue ? 0x434857 : (coat == Cat.golden || coat == Cat.silver) ? 0xd8706e : 0xae625f)
        mouthColor = Cat.rgb(coat == 0 || coat == Cat.siamese ? 0xf7b6a4 : coat == Cat.blue ? 0x3a3f4d : 0x673f39)
        fur = Cat.rgb(Cat.furs[coat])
        stripe = Cat.rgb(Cat.marks[coat])
        iris = Cat.rgb(Cat.irises[coat])
        seam = Cat.rgb(Cat.rims[coat])
        border = Cat.rgb(coat == 2 ? 0x827c91 : coat == 3 ? 0x8b695b : coat == Cat.siamese ? 0x896760 : coat == Cat.cow ? 0x585364 : coat == Cat.ragdoll ? 0x8b7064 : coat == Cat.golden ? 0x8e6340 : coat == Cat.silver ? 0x6d7688 : 0xf6f6f3)
        pupil = Cat.rgb(coat == 0 ? 0x0d0b17 : coat == 1 ? 0x1d0d04 : (coat == Cat.siamese || coat == Cat.ragdoll) ? 0x191422 : 0x241f28)
        muzzle = Cat.rgb(coat == 4 ? 0xf3f4f5 : 0xffda9e)
        apricot = Cat.rgb(0xf48c45); peach = Cat.rgb(0xff918b)
        shadeLo = Cat.rgb(coat == 0 ? 0x090810 : coat == 1 ? 0xc96228 : coat == 2 ? 0xd7d6e6 : coat == 3 ? 0xd4b6a4 : coat == 4 ? 0x8f9aad : coat == 5 ? 0x8d6347 : coat == Cat.cow ? 0xd5d4e2 : coat == Cat.ragdoll ? 0xdcc8ba : coat == Cat.blue ? 0x4b5568 : coat == Cat.golden ? 0xd6a468 : coat == Cat.silver ? 0xc9d2df : 0xc7a387)
        shadeHi = Cat.rgb(coat == 0 ? 0x3a3552 : (coat == 2 || coat == Cat.cow || coat == Cat.silver) ? 0xffffff : coat == Cat.blue ? 0xb4c2d8 : 0xfff9ee)
        lid = coat == 0 ? iris : (coat == Cat.siamese || coat == Cat.ragdoll) ? Cat.rgb(0xa5dbfd) : coat == Cat.blue ? Cat.rgb(0x282e3b) : Cat.rgb(0x36222b)
        velvetHiK = coat == 0 ? 0.46 : coat == 2 ? 0 : (coat == Cat.cow || coat == Cat.silver) ? 0.14 : coat == Cat.blue ? 0.34 : 0.22
        velvetLoK = coat == 0 ? 0.18 : coat == 2 ? 0.30 : coat == Cat.blue ? 0.28 : coat == Cat.cow ? 0.26 : 0.24

        eyeSize = 5.53 + 0.28 * p.spark
        eyeRSq = eyeSize * eyeSize
        invEyeR = 1.0 / eyeSize
        eyeOpen = Ease.limit(p.open * (1 - 1.15 * p.happy))
        let pVal = Ease.bound(p.pupil, -0.6, 1.0)
        let pr = eyeSize - 1.54 + 0.64 * pVal
        pupilRSq = pr * pr
        let narrow = 1 + 0.22 * max(0, -pVal)
        uNarrowSq = narrow * narrow
        glintSq = (1.84 + 0.36 * max(0, pVal)) * Ease.ramp(eyeOpen, 0.18, 0.78)
        glint2Sq = 0.48 * Ease.ramp(eyeOpen, 0.34, 0.86)

        irisX = Ease.bound(p.gazeX, -1, 1) * 0.88
        irisY = Ease.bound(p.gazeY, -1, 1) * 0.77
        let turn = irisX * 0.055
        let eyeY = 1.95 + irisY * 0.61
        let hh = (1 - eyeY * eyeY / 256).squareRoot()
        leftEye = V(20.8 * hh * sin(0.485 + turn), eyeY, 17.2 * hh * cos(0.485 + turn))
        rightEye = V(20.8 * hh * sin(turn - 0.485), eyeY, 17.2 * hh * cos(turn - 0.485))

        brow = body.transform(back)
        bodyFwd = body.transform(forward)
        bodyAcr = body.transform(across)
        invLen = 1.0 / length
        invHead = 1.0 / headSize
        let yang = beat * 2.6
        yarnCa = cos(yang); yarnSa = sin(yang)
        invYarnR = 1.0 / max(1, yarnRadius)

        for j in 0...Cat.segments {
            if coat == 0 || coat == 2 || coat == Cat.blue {
                tailBase[j] = fur
            } else {
                let f = Double(j) / Double(Cat.segments)
                if coat == Cat.siamese { tailBase[j] = Cat.blend(Cat.rgb(0x916650), stripe, Ease.ramp(f, 0, 0.56)) }
                else if coat == Cat.cow { tailBase[j] = Cat.blend(stripe, fur, Ease.ramp(f, 0.76, 0.90)) }
                else if coat == Cat.ragdoll { tailBase[j] = Cat.blend(Cat.rgb(0xa6836c), stripe, Ease.ramp(f, 0.05, 0.65)) }
                else if coat == Cat.golden { tailBase[j] = Cat.blend(Cat.blend(fur, Cat.rgb(0xd29452), 0.35), stripe, Ease.ramp(f, 0.22, 0.85)) }
                else if coat == Cat.silver { tailBase[j] = Cat.blend(fur, stripe, Ease.ramp(f, 0.18, 0.88) * 0.72) }
                else if coat == 3 {
                    let tc = Cat.blend(fur, apricot, Ease.ramp(f, 0.14, 0.36))
                    tailBase[j] = Cat.blend(tc, stripe, Ease.ramp(f, 0.54, 0.78))
                } else {
                    tailBase[j] = f > 0.855 || Ease.fraction(f * 4.6 + 0.11) < 0.33 ? stripe : fur
                }
            }
        }
    }

    func velvet(_ color: UInt32, _ shade: Double) -> UInt32 {
        if shade > 0 { return velvetHiK == 0 ? color : Cat.blend(color, shadeHi, shade * velvetHiK) }
        return Cat.blend(color, shadeLo, -shade * velvetLoK)
    }

    func calicoBody(_ rx: Double, _ ry: Double, _ rz: Double) -> UInt32 {
        let u = (rx * bodyFwd.x + ry * bodyFwd.y + rz * bodyFwd.z) * invLen
        let high = rx * brow.x + ry * brow.y + rz * brow.z
        let side = rx * bodyAcr.x + ry * bodyAcr.y + rz * bodyAcr.z
        let wave = 0.05 * sin(side * 0.22) + 0.04 * cos(high * 0.25)
        let backClip = Ease.ramp(high, -5.5, 4.5)
        let du1 = u - 0.66 + wave, dh1 = high - 7.5, ds1 = side - 5.5
        let g1 = du1 * du1 * (1 / 0.18) + dh1 * dh1 * (1 / 210.0) + ds1 * ds1 * (1 / 260.0)
        var ginger = backClip * Ease.ramp(g1, 1.42, 0.54)
        let du2 = u - 0.10, dh2 = high - 2.5, ds2 = side - 9.0
        let g2 = du2 * du2 * (1 / 0.09) + dh2 * dh2 * (1 / 115.0) + ds2 * ds2 * (1 / 135.0)
        let g2v = Ease.ramp(high, -6.0, 2.5) * Ease.ramp(g2, 1.30, 0.48)
        if g2v > ginger { ginger = g2v }
        let du3 = u - 0.18 - wave, dh3 = high - 8.0, ds3 = side + 5.0
        let c1 = du3 * du3 * (1 / 0.19) + dh3 * dh3 * (1 / 215.0) + ds3 * ds3 * (1 / 260.0)
        let charcoal = backClip * Ease.ramp(c1, 1.42, 0.54)
        let col = ginger > 0 ? Cat.blend(fur, apricot, ginger) : fur
        return charcoal > 0 ? Cat.blend(col, stripe, charcoal) : col
    }

    func cowBody(_ rx: Double, _ ry: Double, _ rz: Double) -> UInt32 {
        let u = (rx * bodyFwd.x + ry * bodyFwd.y + rz * bodyFwd.z) * invLen
        let high = rx * brow.x + ry * brow.y + rz * brow.z
        let side = rx * bodyAcr.x + ry * bodyAcr.y + rz * bodyAcr.z
        let wave = 0.05 * sin(side * 0.20) + 0.04 * cos(high * 0.24)
        let backClip = Ease.ramp(high, -4.5, 5.0)
        let du1 = u - 0.54 + wave, dh1 = high - 8.5, ds1 = side - 3.8
        let g1 = du1 * du1 * (1 / 0.21) + dh1 * dh1 * (1 / 225.0) + ds1 * ds1 * (1 / 255.0)
        var spot = backClip * Ease.ramp(g1, 1.38, 0.52)
        let du2 = u - 0.06 - wave, dh2 = high - 6.5, ds2 = side + 6.5
        let g2 = du2 * du2 * (1 / 0.14) + dh2 * dh2 * (1 / 185.0) + ds2 * ds2 * (1 / 195.0)
        let s2 = Ease.ramp(high, -5.0, 3.5) * Ease.ramp(g2, 1.36, 0.50)
        if s2 > spot { spot = s2 }
        let du3 = u - 0.44, dh3 = high - 1.5, ds3 = side + 10.5
        let g3 = du3 * du3 * (1 / 0.065) + dh3 * dh3 * (1 / 95.0) + ds3 * ds3 * (1 / 115.0)
        let s3 = Ease.ramp(high, -5.5, 2.0) * Ease.ramp(g3, 1.26, 0.46)
        if s3 > spot { spot = s3 }
        return spot > 0 ? Cat.blend(fur, stripe, spot) : fur
    }

    func trunkCoat(_ qx: Double, _ qy: Double, _ qz: Double) -> UInt32 {
        if coat == 0 || coat == 2 || coat == Cat.blue { return fur }
        let rx = qx - hips.x, ry = qy - hips.y, rz = qz - hips.z
        if coat == 3 { return calicoBody(rx, ry, rz) }
        if coat == Cat.cow { return cowBody(rx, ry, rz) }
        let u = (rx * bodyFwd.x + ry * bodyFwd.y + rz * bodyFwd.z) * invLen
        let high = rx * brow.x + ry * brow.y + rz * brow.z
        if coat == Cat.siamese {
            let saddle = Ease.ramp(high, -6, 16) * Ease.ramp(u, 1.2, -0.3)
            return saddle > 0 ? Cat.blend(fur, Cat.rgb(0xc99f77), saddle * 0.68) : fur
        }
        if coat == Cat.ragdoll {
            let saddle = Ease.ramp(high, -1.5, 14.5) * Ease.ramp(u, 1.02, 0.15)
            let fawn = Cat.blend(fur, Cat.rgb(0xc8a98e), saddle * 0.72)
            let spineShade = Ease.ramp(high, 5.0, 16.5) * Ease.ramp(u, 0.88, 0.08)
            return spineShade > 0 ? Cat.blend(fawn, Cat.rgb(0x92705d), spineShade * 0.48) : fawn
        }
        if coat == Cat.golden {
            let tip = Ease.ramp(high, -2.5, 14.0) * Ease.ramp(u, 1.18, -0.15)
            let warm = Cat.blend(fur, Cat.rgb(0xdc9852), tip * 0.78)
            let ridge = Ease.ramp(high, 5.5, 16.5) * Ease.ramp(u, 1.02, -0.05)
            return ridge > 0 ? Cat.blend(warm, stripe, ridge * 0.52) : warm
        }
        if coat == Cat.silver {
            let mist = Ease.ramp(high, -1.0, 15.5) * Ease.ramp(u, 1.15, -0.15)
            let silverC = Cat.blend(fur, Cat.rgb(0xadb7c6), mist * 0.68)
            let ridge = Ease.ramp(high, 6.5, 16.5) * Ease.ramp(u, 1.0, -0.05)
            return ridge > 0 ? Cat.blend(silverC, stripe, ridge * 0.44) : silverC
        }
        if u > 1.08 { return fur }
        if coat == 4 && u < 0.47 {
            let side = rx * bodyAcr.x + ry * bodyAcr.y + rz * bodyAcr.z
            if abs(side) > 8 {
                let whorl = (u - 0.03) * length
                let r = whorl * whorl + (high - 1) * (high - 1)
                if r < 143 { return r < 19 || (r > 58 && r < 126) ? stripe : fur }
            }
        }
        if coat == 1 {
            if u <= -0.17 || u >= 0.94 || high <= -1.5 { return fur }
            let s = (u + 0.16) * 4.25 + 0.06 * sin(high * 0.36 + u * 5)
            let t = Ease.limit((high + 1.5) * (1 / 15.0))
            return abs(s - s.rounded()) < 0.18 * t.squareRoot() ? stripe : fur
        }
        if high <= -5 { return fur }
        let mark = u * (coat == 4 ? 3 : 4) + 0.09 * sin(high * 0.25)
        return abs(mark - mark.rounded()) < 0.038 + 0.16 * Ease.limit((high + 5) * (1 / 16.0)) ? stripe : fur
    }

    func yarnPigment(_ qx: Double, _ qy: Double, _ qz: Double, _ shade: Double) -> UInt32 {
        let rx0 = (qx - yarnPos.x) * invYarnR, ry0 = (qy - yarnPos.y) * invYarnR, rz0 = (qz - yarnPos.z) * invYarnR
        let lx = rx0 * body.side.x + ry0 * body.side.y + rz0 * body.side.z
        let ly = rx0 * body.up.x + ry0 * body.up.y + rz0 * body.up.z
        let lz = rx0 * body.nose.x + ry0 * body.nose.y + rz0 * body.nose.z
        let ry = ly * yarnCa - lz * yarnSa, rz = ly * yarnSa + lz * yarnCa
        let g1 = abs(sin((lx * 0.86 + ry * 0.50) * 13.5))
        let g2 = abs(sin((ry * 0.82 - rz * 0.57) * 12.0 + 0.7))
        let g3 = abs(sin((rz * 0.78 + lx * 0.62) * 11.5 + 1.4))
        let groove = g1 < g2 ? (g1 < g3 ? g1 : g3) : (g2 < g3 ? g2 : g3)
        let pink = Cat.rgb(0xff69b4), deep = Cat.rgb(0xbe2d59), hi = Cat.rgb(0xffd6e6)
        var col = Cat.blend(deep, pink, Ease.ramp(groove, 0.10, 0.38))
        if shade > 0 { col = Cat.blend(col, hi, shade * 0.52) }
        else { col = Cat.blend(col, deep, -shade * 0.38) }
        return col
    }

    func pigment(_ qx: Double, _ qy: Double, _ qz: Double, _ id: UInt8, _ shade: Double) -> UInt32 {
        if isDog { return dogPigment(qx, qy, qz, id, shade) }
        let idx = Int(id)
        if idx == Cat.trunk { return velvet(trunkCoat(qx, qy, qz), shade) }
        if idx >= Cat.tailPart { return velvet(tailBase[idx - Cat.tailPart], shade) }
        if idx == Cat.skull {
            let dx = qx - head.x, dy = qy - head.y, dz = qz - head.z
            let tx = (dx * face.side.x + dy * face.side.y + dz * face.side.z) * invHead
            let ty = (dx * face.up.x + dy * face.up.y + dz * face.up.z) * invHead
            let tz = (dx * face.nose.x + dy * face.nose.y + dz * face.nose.z) * invHead
            return mask(tx, ty, tz, shade)
        }
        if idx == Cat.ear {
            let dx = qx - head.x, dy = qy - head.y, dz = qz - head.z
            let tx = (dx * face.side.x + dy * face.side.y + dz * face.side.z) * invHead
            let ty = (dx * face.up.x + dy * face.up.y + dz * face.up.z) * invHead
            let tz = (dx * face.nose.x + dy * face.nose.y + dz * face.nose.z) * invHead
            var baseColor = coat == 3 ? (tx < 0 ? stripe : apricot) : (coat == Cat.cow || coat == Cat.ragdoll) ? stripe : fur
            if coat == Cat.siamese { baseColor = Cat.blend(fur, stripe, Ease.ramp(ty, 7, 19)) }
            else if coat == Cat.golden { baseColor = Cat.blend(fur, stripe, Ease.ramp(ty, 8, 25) * 0.82) }
            else if coat == Cat.silver { baseColor = Cat.blend(fur, stripe, Ease.ramp(ty, 10, 26) * 0.72) }
            if ty > 16 && ty < 28.5 && tz > 1.7 {
                let ax = abs(tx) - 12.4
                if abs(ax) < (28.6 - ty) * 0.34 && ax * ax + (ty - 20) * (ty - 20) * 0.23 < 13 {
                    return Cat.blend(baseColor, peach, coat == 0 ? 0.7 : coat == Cat.blue ? 0.48 : 0.64)
                }
            }
            return velvet(baseColor, shade)
        }
        if idx == Cat.yarn { return yarnPigment(qx, qy, qz, shade) }
        // 腿 / 爪
        let legI = (idx - Cat.leg) & 3
        var lcol = fur
        let m = mounts[legI], pw = paws[legI]
        let mdx = qx - m.x, mdy = qy - m.y, mdz = qz - m.z
        let mSq = mdx * mdx + mdy * mdy + mdz * mdz
        let rootBlend = mSq >= 225 ? 0 : mSq <= 25 ? 1 : Ease.ramp(mSq.squareRoot(), 15.0, 5.0)
        if coat == Cat.siamese {
            let pdx = qx - pw.x, pdy = qy - pw.y, pdz = qz - pw.z
            let along = (pdx * pdx + pdy * pdy + pdz * pdz).squareRoot()
            let w = Ease.ramp(along, legI < 2 ? 16.5 : 18.8, 7)
            let topFur = rootBlend > 0 ? Cat.blend(fur, trunkCoat(qx, qy, qz), rootBlend) : fur
            lcol = Cat.blend(Cat.blend(topFur, Cat.rgb(0xa87e64), Ease.ramp(along, 23, 11)), stripe, w)
        } else if coat == 3 {
            if rootBlend > 0 { lcol = Cat.blend(fur, calicoBody(qx - hips.x, qy - hips.y, qz - hips.z), rootBlend) }
        } else if coat == Cat.cow {
            if rootBlend > 0 { lcol = Cat.blend(fur, cowBody(qx - hips.x, qy - hips.y, qz - hips.z), rootBlend) }
        } else if coat == Cat.ragdoll || coat == Cat.blue || coat == Cat.golden || coat == Cat.silver {
            if rootBlend > 0 && coat != Cat.blue { lcol = Cat.blend(fur, trunkCoat(qx, qy, qz), rootBlend * 0.75) }
        } else if coat == 1 {
            if rootBlend > 0 { lcol = Cat.blend(fur, trunkCoat(qx, qy, qz), rootBlend * 0.85) }
            if legI >= 2 {
                let t = (qx - pw.x) * body.up.x + (qy - pw.y) * body.up.y + (qz - pw.z) * body.up.z
                if t > 5 && t < 16 && abs(t - 11) < 3.25 && abs(t - 11) > 2 && abs(mdx * body.side.x + mdy * body.side.y + mdz * body.side.z) > 4.5 {
                    lcol = stripe
                }
            }
        } else if coat >= 4 {
            if rootBlend > 0 { lcol = Cat.blend(fur, trunkCoat(qx, qy, qz), rootBlend * 0.85) }
            let pdx = qx - pw.x, pdy = qy - pw.y, pdz = qz - pw.z
            let d = pdx * pdx + pdy * pdy + pdz * pdz
            if d < 105 && legI < 2 { lcol = muzzle }
            else if (d > 70 && d < 108) || (d > 167 && d < 220) { lcol = stripe }
        }
        if idx >= Cat.tip {
            let sole = legSole[legI]
            if sole > 0.12 {
                let pc = pawCenters[legI]
                let pa = pawAxes[legI]
                let px = qx - pc.x, py = qy - pc.y, pz = qz - pc.z
                let ly = (px * pa.up.x + py * pa.up.y + pz * pa.up.z) * (1 / 1.055)
                if ly < -0.9 {
                    let lx = (px * pa.side.x + py * pa.side.y + pz * pa.side.z) * (1 / 1.055)
                    let lz = (px * pa.nose.x + py * pa.nose.y + pz * pa.nose.z) * (1 / 1.055)
                    let mainPad = lx * lx * (1 / 6.2) + (lz + 0.85) * (lz + 0.85) * (1 / 3.9)
                    let toeC = lx * lx * (1 / 1.32) + (lz - 3.68) * (lz - 3.68) * (1 / 1.48)
                    let toeL = (lx - 2.76) * (lx - 2.76) * (1 / 1.22) + (lz - 2.54) * (lz - 2.54) * (1 / 1.34)
                    let toeR = (lx + 2.76) * (lx + 2.76) * (1 / 1.22) + (lz - 2.54) * (lz - 2.54) * (1 / 1.34)
                    if mainPad < 1 || toeC < 1 || toeL < 1 || toeR < 1 {
                        var pad = coat == 0 ? Cat.rgb(0x664e5f) : coat == Cat.siamese ? Cat.rgb(0x7c4e53) : coat == Cat.blue ? Cat.rgb(0x565466) : coat == Cat.golden ? Cat.rgb(0x5c3e34) : coat == Cat.silver ? Cat.rgb(0x585664) : Cat.rgb(0xff9ea7)
                        let lifted = legI == 0 ? p.wristL : legI == 1 ? p.wristR : 0
                        if lifted > 0 { pad = Cat.blend(pad, Cat.rgb(0xff9baf), lifted * 0.90) }
                        return Cat.blend(velvet(lcol, shade), pad, Ease.ramp(sole, 0.12, 0.45))
                    }
                }
            }
        }
        return velvet(lcol, shade)
    }

    func markings(_ tx: Double, _ ty: Double, _ tz: Double) -> UInt32 {
        if isDog { return dogMarkings(tx, ty, tz) }
        let x = abs(tx)
        if coat == Cat.siamese {
            if tz <= 1 { return fur }
            let eye = (x - 7.3) * (x - 7.3) * (1 / 110.0) + (ty + 0.25) * (ty + 0.25) * (1 / 84.0)
            let nose = x * x * (1 / 142.0) + (ty + 5) * (ty + 5) * (1 / 114.0)
            let maskV = eye < nose ? eye : nose
            let depth = Ease.ramp(tz, 1, 10)
            let warm = Cat.blend(fur, Cat.rgb(0xb48667), depth * Ease.ramp(maskV, 2.35, 0.72))
            return Cat.blend(warm, stripe, depth * Ease.ramp(maskV, 1.64, 0.36))
        }
        if coat == 2 && tz > 0 && ty > 0 {
            let u = x * (1 / 7.6)
            if u < 1 {
                let v = (0.75 * tz - 0.661 * ty) * 1.25
                if v >= -1.8 - 5.9 * (4 * u * (1 - u)).squareRoot() && v <= 9.2 - 11 * u * u.squareRoot() { return stripe }
            }
        }
        if coat == 3 {
            let w = 1.4 * sin(0.18 * tz)
            let dxC = tx + 11.5 - w, dyC = ty - 10.2, dzC = tz + 1.5
            let dChar = dxC * dxC * (1 / 185.0) + dyC * dyC * (1 / 115.0) + dzC * dzC * (1 / 320.0)
            let dxG = tx - 11.8 - w, dyG = ty - 9.6, dzG = tz + 0.5
            let dGing = dxG * dxG * (1 / 195.0) + dyG * dyG * (1 / 125.0) + dzG * dzG * (1 / 320.0)
            let kChar = Ease.ramp(dChar, 1.28, 0.62) * Ease.ramp(tx, 1.5, -3.0)
            let kGing = Ease.ramp(dGing, 1.28, 0.62) * Ease.ramp(tx, -1.5, 3.0)
            let col = kGing > 0 ? Cat.blend(fur, apricot, kGing) : fur
            return kChar > 0 ? Cat.blend(col, stripe, kChar) : col
        }
        if coat == Cat.cow {
            let frontFade = Ease.ramp(tz, 1.0, 8.5)
            let blazeWidth = 1.0 + max(0, 11.5 - ty) * 0.46
            let blaze = 1.0 - frontFade * (1.0 - Ease.ramp(x, blazeWidth, blazeWidth + 3.6))
            let crown = Ease.ramp(ty, 5.6 - 0.24 * tz + 0.08 * x, 10.8 - 0.24 * tz + 0.08 * x) * blaze
            let backCap = Ease.ramp(tz, 4.5, -4.5) * Ease.ramp(ty, -4.5, 3.5)
            let w = 0.9 * sin(0.18 * tz)
            let dxL = tx + 11.4 - w, dyL = ty - 9.0, dzL = tz - 1.0
            let dL = dxL * dxL * (1 / 185.0) + dyL * dyL * (1 / 118.0) + dzL * dzL * (1 / 310.0)
            let dxR = tx - 11.8 - w, dyR = ty - 8.2, dzR = tz - 1.2
            let dR = dxR * dxR * (1 / 195.0) + dyR * dyR * (1 / 128.0) + dzR * dzR * (1 / 310.0)
            let bangsL = Ease.ramp(dL, 1.30, 0.58) * blaze
            let bangsR = Ease.ramp(dR, 1.32, 0.58) * blaze
            var k = crown
            if backCap > k { k = backCap }
            if bangsL > k { k = bangsL }
            if bangsR > k { k = bangsR }
            k *= Ease.ramp(ty, -2.0, 2.6)
            return k > 0 ? Cat.blend(fur, stripe, k) : fur
        }
        if coat == Cat.ragdoll {
            let frontFade = Ease.ramp(tz, 0.5, 8.0)
            let blazeWidth = 1.1 + max(0, 11.2 - ty) * 0.54
            let blaze = 1.0 - frontFade * (1.0 - Ease.ramp(x, blazeWidth, blazeWidth + 4.0))
            let crown = Ease.ramp(ty, 5.0 - 0.22 * tz, 10.5 - 0.22 * tz) * blaze
            let backCap = Ease.ramp(tz, 4.0, -4.5) * Ease.ramp(ty, -4.0, 4.0)
            let dx = x - 11.2, dy = ty - 5.8, dz = tz - 2.2
            let cheekMask = Ease.ramp(dx * dx * (1 / 145.0) + dy * dy * (1 / 115.0) + dz * dz * (1 / 240.0), 1.35, 0.52) * blaze
            var k = crown
            if backCap > k { k = backCap }
            if cheekMask > k { k = cheekMask }
            k *= Ease.ramp(ty, -3.2, 2.4)
            let warm = Cat.blend(fur, Cat.rgb(0xb48e76), Ease.limit(k * 1.15) * 0.65)
            return k > 0 ? Cat.blend(warm, stripe, Ease.ramp(k, 0.20, 0.92)) : fur
        }
        if coat == Cat.blue { return fur }
        if coat == Cat.golden {
            let crown = Ease.ramp(ty, 4.0 - 0.18 * tz, 14.5 - 0.18 * tz)
            let backMist = Ease.ramp(tz, 5.0, -4.0) * Ease.ramp(ty, -5.0, 6.0) * 0.62
            let k = crown > backMist ? crown : backMist
            let warm = Cat.blend(fur, Cat.rgb(0xdc9852), k * 0.75)
            return k > 0.25 ? Cat.blend(warm, stripe, Ease.ramp(k, 0.25, 1.0) * 0.48) : warm
        }
        if coat == Cat.silver {
            let crown = Ease.ramp(ty, 5.0 - 0.16 * tz, 15.0 - 0.16 * tz)
            let backMist = Ease.ramp(tz, 5.0, -4.0) * Ease.ramp(ty, -5.0, 6.0) * 0.58
            let k = crown > backMist ? crown : backMist
            let mist = Cat.blend(fur, Cat.rgb(0xaeb8c8), k * 0.65)
            return k > 0.3 ? Cat.blend(mist, stripe, Ease.ramp(k, 0.3, 1.0) * 0.38) : mist
        }
        if (coat == 1 || coat >= 4) && tz > 5.6 {
            if coat >= 4 && ty < -2.4 && tx * tx * (1 / 72.4) + (ty + 7.2) * (ty + 7.2) * (1 / 16.6) < 1 { return muzzle }
            if ty > 4.8 && (x < 0.17 * (ty - 4) || abs(x - 3.68 - 0.2 * ty) < 0.17 * (ty - 5.6)) { return stripe }
            if x > 12.8 && x < 20 && abs(abs(ty + 0.18 * (x - 12.8) + 2.4) - 2) < 1.04 { return stripe }
        }
        return fur
    }

    func mask(_ tx: Double, _ ty: Double, _ tz: Double, _ shade: Double) -> UInt32 {
        let baseColor = velvet(markings(tx, ty, tz), shade)
        if tz < 4.5 { return baseColor }
        let ax = abs(tx)
        let eye = tx > 0 ? leftEye : rightEye
        let u = (tx - eye.x) * 1.035, v = ty - eye.y
        let rLim = eyeSize + 1.0
        if abs(u) < rLim && abs(v) < rLim {
            if p.dizzy > 0.12 {
                let d2 = u * u + v * v
                if d2 < eyeRSq {
                    let d = d2.squareRoot()
                    if cos(atan2(v, u) - d * 3.05 + p.phase * Ease.tau) > 0.05 { return lid }
                }
            } else {
                let arc = (1.22 - 2.32 * u * u / eyeRSq) * (2 * Ease.ramp(p.happy, 0.12, 0.58) - 1)
                let seamY = arc * (1 - eyeOpen)
                let aperture = eyeSize * eyeOpen + 0.25
                let d = u * u + v * v
                if eyeOpen < 0.48 && abs(u) < eyeSize * 0.95 && abs(v - seamY - aperture * 0.46) < 0.99 { return lid }
                if eyeOpen > 0.12 && d < eyeRSq && abs(v - seamY) < aperture {
                    if (coat == Cat.golden || coat == Cat.silver) && d > eyeRSq * 0.80 { return Cat.rgb(0x2c2832) }
                    let x = u - irisX, y = v - irisY
                    let glow = (x + 1.32) * (x + 1.32) + (y - 1.6) * (y - 1.6)
                    if glow < glintSq || (x - 1.45) * (x - 1.45) + (y + 1.15) * (y + 1.15) < glint2Sq { return Cat.rgb(0xfffefc) }
                    if x * x * uNarrowSq + y * y >= pupilRSq { return Cat.blend(iris, Cat.rgb(0xfff7d7), Ease.limit(-v * invEyeR) * 0.60) }
                    return pupil
                }
            }
        }
        if p.mouth > 0.08 && ax < 6 && ty < -2 {
            let y = (ty + 6.75) / p.mouth
            let m = tx * tx * (1 / 19.0) + y * y * (1 / 16.0)
            if m < 1 {
                if y > 1.55 && abs(ax - 2.25) < 0.58 * (y - 1.55) { return Cat.rgb(0xfff6e6) }
                return y < -0.35 + 0.12 * tx * tx ? peach : Cat.rgb(coat == 0 ? 0xa32a38 : 0x7c3235)
            }
        }
        if ty < -0.8 && ty > -9 && ax > 7.7 {
            let d = (ax - 12.65) * (ax - 12.65) * (1 / 17.0) + (ty + 4.15) * (ty + 4.15) * (1 / 4.5)
            if d < 1 { return Cat.blend(baseColor, Cat.rgb(0xff8c92), (0.36 + 0.46 * p.blush) * (1 - d * d)) }
        }
        if ax < 3.5 && ty < -1.5 && ty > -6.7 {
            if ty > -3.95 && ty < -1.96 && ax < (ty + 4.08) * 0.94 && ax < 1.65 {
                return noseColor
            }
            if p.mouth < 0.13 && abs(ty + 4.1 + p.smile * 0.58 - 0.44 * (ax - 1.5) * (ax - 1.5)) < 0.48 && ax < 2.94 {
                return mouthColor
            }
        }
        return baseColor
    }
}
