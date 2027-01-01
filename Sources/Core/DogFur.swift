import Foundation

// 狗狗的 10 种毛色、花纹与五官着色（复用猫的 3D 表面引擎与 Kitten 姿态）
extension Cat {
    static let dogFurs: [Int] = [0xf2b45a, 0xf5e5c0, 0x8f98a6, 0xe3a24e, 0xe9a153, 0xfffdf7, 0x26262c, 0xc2c8d0, 0xc78a46, 0xfffdf9]
    static let dogMarks: [Int] = [0xc07a30, 0xd4b98a, 0x3b404b, 0xb1712c, 0xb8752f, 0xe9e3d6, 0xf7f4ec, 0x333842, 0x282420, 0xefe8db]
    static let dogIrises: [Int] = [0x4f3319, 0x4a3018, 0x7cc9f0, 0x4f3319, 0x543718, 0x33261c, 0x5a3a1c, 0x7a5a2c, 0x4a3018, 0x35281e]
    static let dogRims: [Int] = [0x8a5420, 0x9c7c4a, 0x4a505c, 0x8a5622, 0x8c5924, 0xa19787, 0x232326, 0x50555e, 0x4f3a20, 0xa79d8c]

    static func dogIsFloppy(_ b: Int) -> Bool { b == 0 || b == 1 || b == 6 || b == 7 }

    static let dogWhite = 0xfdfbf6

    func paletteDog() {
        fur = Cat.rgb(Cat.dogFurs[breed]); stripe = Cat.rgb(Cat.dogMarks[breed])
        iris = Cat.rgb(Cat.dogIrises[breed]); seam = Cat.rgb(Cat.dogRims[breed])
        border = Cat.rgb(breed == 5 || breed == 9 ? 0x9c9384 : breed == 6 ? 0x232326 : breed == 1 ? 0x8a6a3c : 0x7a4a1c)
        pupil = Cat.rgb(0x1b1512)
        muzzle = fur; peach = Cat.rgb(0xff918b); apricot = fur
        noseColor = Cat.rgb(0x2c2624); mouthColor = Cat.rgb(0x4a3430)
        shadeLo = Cat.blend(Cat.rgb(Cat.dogFurs[breed]), Cat.rgb(0x3a3028), 0.45)
        shadeHi = (breed == 1 || breed == 5 || breed == 9) ? Cat.rgb(0xffffff) : Cat.rgb(0xfff3dd)
        lid = Cat.rgb(0x33261c)
        velvetHiK = (breed == 1 || breed == 5 || breed == 9) ? 0.10 : 0.20
        velvetLoK = 0.24

        eyeSize = 5.53 + 0.28 * p.spark
        eyeRSq = eyeSize * eyeSize
        invEyeR = 1.0 / eyeSize
        eyeOpen = Ease.limit(p.open * (1 - 1.15 * p.happy))
        let pVal = Ease.bound(p.pupil, -0.6, 1.0)
        let pr = eyeSize - 1.54 + 0.64 * pVal
        pupilRSq = pr * pr
        uNarrowSq = 1.0 // 狗是圆瞳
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
            let f = Double(j) / Double(Cat.segments)
            switch breed {
            case 2: tailBase[j] = Cat.blend(fur, Cat.rgb(0xfdfbf6), Ease.ramp(f, 0.5, 0.85))
            case 3: tailBase[j] = Cat.blend(fur, Cat.rgb(0xfff2dc), Ease.ramp(f, 0.5, 0.9) * 0.75)
            case 4: tailBase[j] = Cat.blend(fur, Cat.rgb(0xfffaf0), Ease.ramp(f, 0.55, 0.82))
            case 6: tailBase[j] = Cat.blend(fur, stripe, Ease.ramp(f, 0.70, 0.88))
            case 7: tailBase[j] = Cat.blend(fur, Cat.rgb(0xfaf8f2), Ease.ramp(f, 0.55, 0.84))
            case 8: tailBase[j] = Cat.blend(fur, stripe, Ease.ramp(f, 0.52, 0.86))
            default: tailBase[j] = fur
            }
        }
    }

    func dogTrunkCoat(_ qx: Double, _ qy: Double, _ qz: Double) -> UInt32 {
        let rx = qx - hips.x, ry = qy - hips.y, rz = qz - hips.z
        let u = (rx * bodyFwd.x + ry * bodyFwd.y + rz * bodyFwd.z) * invLen
        let high = rx * brow.x + ry * brow.y + rz * brow.z
        let side = rx * bodyAcr.x + ry * bodyAcr.y + rz * bodyAcr.z
        let belly = Ease.ramp(high, -3.0, 2.0)
        let top = Ease.ramp(high, 5.5, 15.0)
        switch breed {
        case 0:
            let c = Cat.blend(fur, Cat.rgb(0xffe7bf), belly * 0.78)
            return Cat.blend(c, stripe, top * 0.22)
        case 1:
            return Cat.blend(fur, Cat.rgb(0xfff6e4), belly * 0.75)
        case 2:
            let white = Cat.rgb(0xfdfbf6)
            let chest = Ease.ramp(u, 0.45, 0.75) * Ease.ramp(high, 4, -4) * 0.6
            let w = min(1, max(belly, chest))
            var c = Cat.blend(fur, white, w)
            c = Cat.blend(c, Cat.rgb(0x6f7886), top * 0.45)
            return Cat.blend(c, stripe, Ease.ramp(high, 9, 17) * Ease.ramp(u, 0.9, 0.4) * 0.5)
        case 3:
            let chest = Ease.ramp(u, 0.55, 0.8) * Ease.ramp(high, 3, -3) * 0.6
            return Cat.blend(fur, Cat.rgb(0xfff2dc), min(1, max(belly, chest)) * 0.92)
        case 4:
            let collar = Ease.ramp(u, 0.62, 0.85) * Ease.ramp(high, 6.5, 1.5)
            return Cat.blend(fur, Cat.rgb(0xfffaf0), min(1, max(belly, collar)) * 0.94)
        case 5:
            return Cat.blend(fur, Cat.rgb(0xf2ece0), belly * 0.35)
        case 6:
            let collar = Ease.ramp(u, 0.60, 0.78) * Ease.ramp(high, -1, 5)
            return Cat.blend(fur, stripe, min(1, max(belly * 1.05, collar * 0.95)))
        case 7:
            let white = Cat.rgb(0xfaf8f2), copper = Cat.rgb(0xb96f38)
            let mottle = 0.5 + 0.5 * sin(u * 13 + side * 0.21 + high * 0.17)
            var c = Cat.blend(fur, Cat.rgb(0x8b939f), Ease.ramp(mottle, 0.35, 0.85) * 0.55)
            c = Cat.blend(c, Cat.rgb(0x3a3f47), Ease.ramp(mottle, 0.25, 0.05) * 0.7)
            let collar = Ease.ramp(u, 0.58, 0.76) * Ease.ramp(high, 5, 0)
            c = Cat.blend(c, white, min(1, max(belly * 1.05, collar)) * 0.92)
            return Cat.blend(c, copper, Ease.ramp(high, 8, 3) * Ease.ramp(u, 0.22, 0.55) * 0.35)
        case 8:
            let saddle = Ease.ramp(high, 2.5, 8.5) * Ease.ramp(u, 1.12, 0.55) * Ease.ramp(u, -0.2, 0.12)
            let c = Cat.blend(fur, Cat.rgb(0xe0a45a), Ease.ramp(high, 2, 8) * 0.35)
            return Cat.blend(c, stripe, saddle * 0.95)
        default:
            return Cat.blend(fur, Cat.rgb(0xf4eee2), belly * 0.35)
        }
    }

    func dogMarkings(_ tx: Double, _ ty: Double, _ tz: Double) -> UInt32 {
        let x = abs(tx)
        let white = Cat.rgb(0xfdfbf6)
        switch breed {
        case 0:
            let m = Ease.ramp(tz, 3, 12) * Ease.ramp(ty, 1.5, -3.5)
            return Cat.blend(fur, Cat.rgb(0xfff0d6), m * 0.85)
        case 1:
            let m = Ease.ramp(tz, 3, 12) * Ease.ramp(ty, 1.5, -3.5)
            return Cat.blend(fur, Cat.rgb(0xfff8ea), m * 0.8)
        case 2:
            var w = Ease.ramp(x, 3.2, 0.6) * Ease.ramp(tz, -1, 3)
            w = max(w, Ease.ramp(ty, 3.5, -1.0) * Ease.ramp(tz, -2, 2) * 0.8)
            let browD = (x - 7.2) * (x - 7.2) * (1 / 6.5) + (ty - 7.6) * (ty - 7.6) * (1 / 5.2)
            w = max(w, Ease.ramp(browD, 1.25, 0.55) * 0.95)
            return Cat.blend(fur, white, min(1, w * 0.95))
        case 3:
            let m = Ease.ramp(ty, 3.0, -1.6) * Ease.ramp(tz, -2, 2)
            return Cat.blend(fur, Cat.rgb(0xfff2dc), m * 0.94)
        case 4:
            let blaze = Ease.ramp(x, 3.2, 0.8) * Ease.ramp(tz, -3, 2)
            let muzzleW = Ease.ramp(ty, -2.0, -6.0) * Ease.ramp(tz, 1, 6)
            return Cat.blend(fur, Cat.rgb(0xfffaf0), min(1, max(blaze, muzzleW)) * 0.95)
        case 5:
            return fur
        case 6:
            let blaze = Ease.ramp(x, 2.8, 0.8) * Ease.ramp(tz, -2, 3)
            let muzzleW = Ease.ramp(ty, -1.8, -5.5) * Ease.ramp(tz, 2, 7)
            return Cat.blend(fur, stripe, min(1, max(blaze, muzzleW)))
        case 7:
            let blaze = Ease.ramp(x, 3.0, 0.9) * Ease.ramp(tz, -2, 2)
            let cheek = Ease.ramp(abs(x - 10.5), 4.5, 1.6) * Ease.ramp(ty, -3, 2) * Ease.ramp(ty, 9, 5) * Ease.ramp(tz, 0, 4)
            var c = Cat.blend(fur, Cat.rgb(0x3a3f47), 0.35)
            c = Cat.blend(c, Cat.rgb(0xb96f38), cheek * 0.85)
            return Cat.blend(c, Cat.rgb(0xfaf8f2), blaze * 0.95)
        case 8:
            let dark = Ease.ramp(tz, 5, 12) * Ease.ramp(ty, 1.5, -5.5)
            let maskT = Ease.ramp(ty, 4.5, 9) * Ease.ramp(tz, -3, 1) * 0.35
            return Cat.blend(fur, stripe, min(1, max(dark, maskT)))
        default:
            return Cat.blend(fur, Cat.rgb(0xf4eee2), Ease.ramp(ty, 6, -2) * 0.25)
        }
    }

    func dogEarColor(_ ty: Double) -> UInt32 {
        switch breed {
        case 0: return stripe
        case 1: return Cat.blend(fur, stripe, 0.4)
        case 2: return Cat.blend(fur, stripe, Ease.ramp(ty, 10, 22) * 0.6)
        case 7: return Cat.blend(fur, Cat.rgb(0xb96f38), 0.5)
        case 8: return Cat.blend(fur, stripe, Ease.ramp(ty, 14, 24) * 0.85)
        default: return fur
        }
    }

    func dogPigment(_ qx: Double, _ qy: Double, _ qz: Double, _ id: UInt8, _ shade: Double) -> UInt32 {
        let idx = Int(id)
        if idx == Cat.trunk { return velvet(dogTrunkCoat(qx, qy, qz), shade) }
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
            let baseColor = dogEarColor(ty)
            if ty > 16 && ty < 28.5 && tz > 1.7 {
                let ax = abs(tx) - 12.4
                if abs(ax) < (28.6 - ty) * 0.34 && ax * ax + (ty - 20) * (ty - 20) * 0.23 < 13 {
                    return Cat.blend(baseColor, peach, 0.55)
                }
            }
            return velvet(baseColor, shade)
        }
        if idx == Cat.yarn { return yarnPigment(qx, qy, qz, shade) }
        // 腿 / 爪
        let legI = (idx - Cat.leg) & 3
        let pw = paws[legI], m = mounts[legI]
        let pdx = qx - pw.x, pdy = qy - pw.y, pdz = qz - pw.z
        let along = (pdx * pdx + pdy * pdy + pdz * pdz).squareRoot()
        let mdx = qx - m.x, mdy = qy - m.y, mdz = qz - m.z
        let mSq = mdx * mdx + mdy * mdy + mdz * mdz
        let rootBlend = mSq >= 225 ? 0 : mSq <= 25 ? 1 : Ease.ramp(mSq.squareRoot(), 15.0, 5.0)
        var lcol = fur
        switch breed {
        case 0:
            lcol = Cat.blend(fur, Cat.rgb(0xffe7bf), rootBlend * 0.35)
        case 1:
            lcol = Cat.blend(fur, Cat.rgb(0xfff6e4), rootBlend * 0.3)
        case 2:
            lcol = Cat.blend(fur, Cat.rgb(0xfdfbf6), Ease.ramp(along, 17, 7))
        case 3:
            lcol = Cat.blend(fur, Cat.rgb(0xfff2dc), Ease.ramp(along, 17, 7))
        case 4:
            lcol = Cat.blend(fur, Cat.rgb(0xfffaf0), Ease.ramp(along, 15, 6))
        case 5, 9:
            lcol = fur
        case 6:
            lcol = Cat.blend(fur, stripe, Ease.ramp(along, 22, 10))
        case 7:
            let white = Cat.rgb(0xfaf8f2)
            lcol = Cat.blend(fur, Cat.rgb(0xb96f38), rootBlend * 0.5)
            lcol = Cat.blend(lcol, white, Ease.ramp(along, 16, 6))
        case 8:
            lcol = Cat.blend(fur, Cat.rgb(0xe0a45a), rootBlend * 0.3)
            lcol = Cat.blend(lcol, stripe, Ease.ramp(along, 9, 2) * 0.3)
        default:
            lcol = fur
        }
        if idx >= Cat.tip {
            let sole = legSole[legI]
            if sole > 0.12 {
                let pc = pawCenters[legI], pa = pawAxes[legI]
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
                        let pad = breed == 5 || breed == 9 || breed == 1 ? Cat.rgb(0xffb3b0) : Cat.rgb(0x4a3f3c)
                        let lifted = legI == 0 ? p.wristL : legI == 1 ? p.wristR : 0
                        let pc2 = lifted > 0 ? Cat.blend(pad, Cat.rgb(0xff9baf), lifted * 0.8) : pad
                        return Cat.blend(velvet(lcol, shade), pc2, Ease.ramp(sole, 0.12, 0.45))
                    }
                }
            }
        }
        return velvet(lcol, shade)
    }
}
