//
//  PingFangTTCBuilder.swift
//  lara (patched)
//  Turns any single-face TTF/OTF into a PingFangUI-compatible 268-face TTC.
//

import Foundation

enum PingFangTTCBuilder {
    struct Face {
        let ps: String
        let family: String
        let style: String
    }

    static let faces: [Face] = [
        Face(ps: ".PingFangHK-Bold", family: ".PingFang HK", style: "Bold"),
        Face(ps: ".PingFangHK-Heavy", family: ".PingFang HK", style: "Heavy"),
        Face(ps: ".PingFangHK-Light", family: ".PingFang HK", style: "Light"),
        Face(ps: ".PingFangHK-Medium", family: ".PingFang HK", style: "Medium"),
        Face(ps: ".PingFangHK-Regular", family: ".PingFang HK", style: "Regular"),
        Face(ps: ".PingFangHK-Semibold", family: ".PingFang HK", style: "Semibold"),
        Face(ps: ".PingFangHK-Thin", family: ".PingFang HK", style: "Thin"),
        Face(ps: ".PingFangHK-Ultralight", family: ".PingFang HK", style: "Ultralight"),
        Face(ps: ".PingFangMO-Bold", family: ".PingFang MO", style: "Bold"),
        Face(ps: ".PingFangMO-Heavy", family: ".PingFang MO", style: "Heavy"),
        Face(ps: ".PingFangMO-Light", family: ".PingFang MO", style: "Light"),
        Face(ps: ".PingFangMO-Medium", family: ".PingFang MO", style: "Medium"),
        Face(ps: ".PingFangMO-Regular", family: ".PingFang MO", style: "Regular"),
        Face(ps: ".PingFangMO-Semibold", family: ".PingFang MO", style: "Semibold"),
        Face(ps: ".PingFangMO-Thin", family: ".PingFang MO", style: "Thin"),
        Face(ps: ".PingFangMO-Ultralight", family: ".PingFang MO", style: "Ultralight"),
        Face(ps: ".PingFangSC-Bold", family: ".PingFang SC", style: "Bold"),
        Face(ps: ".PingFangSC-Heavy", family: ".PingFang SC", style: "Heavy"),
        Face(ps: ".PingFangSC-Light", family: ".PingFang SC", style: "Light"),
        Face(ps: ".PingFangSC-Medium", family: ".PingFang SC", style: "Medium"),
        Face(ps: ".PingFangSC-Regular", family: ".PingFang SC", style: "Regular"),
        Face(ps: ".PingFangSC-Semibold", family: ".PingFang SC", style: "Semibold"),
        Face(ps: ".PingFangSC-Thin", family: ".PingFang SC", style: "Thin"),
        Face(ps: ".PingFangSC-Ultralight", family: ".PingFang SC", style: "Ultralight"),
        Face(ps: ".PingFangTC-Bold", family: ".PingFang TC", style: "Bold"),
        Face(ps: ".PingFangTC-Heavy", family: ".PingFang TC", style: "Heavy"),
        Face(ps: ".PingFangTC-Light", family: ".PingFang TC", style: "Light"),
        Face(ps: ".PingFangTC-Medium", family: ".PingFang TC", style: "Medium"),
        Face(ps: ".PingFangTC-Regular", family: ".PingFang TC", style: "Regular"),
        Face(ps: ".PingFangTC-Semibold", family: ".PingFang TC", style: "Semibold"),
        Face(ps: ".PingFangTC-Thin", family: ".PingFang TC", style: "Thin"),
        Face(ps: ".PingFangTC-Ultralight", family: ".PingFang TC", style: "Ultralight"),
        Face(ps: ".PingFangUIDisplayHK-Bold", family: ".PingFang UI HK", style: "Bold Display"),
        Face(ps: ".PingFangUIDisplayHK-Default", family: ".PingFang UI HK", style: "Default Display"),
        Face(ps: ".PingFangUIDisplayHK-Heavy", family: ".PingFang UI HK", style: "Heavy Display"),
        Face(ps: ".PingFangUIDisplayHK-Light", family: ".PingFang UI HK", style: "Light Display"),
        Face(ps: ".PingFangUIDisplayHK-Medium", family: ".PingFang UI HK", style: "Medium Display"),
        Face(ps: ".PingFangUIDisplayHK-Regular", family: ".PingFang UI HK", style: "Regular Display"),
        Face(ps: ".PingFangUIDisplayHK-Semibold", family: ".PingFang UI HK", style: "Semibold Display"),
        Face(ps: ".PingFangUIDisplayHK-Thin", family: ".PingFang UI HK", style: "Thin Display"),
        Face(ps: ".PingFangUIDisplayHK-Ultralight", family: ".PingFang UI HK", style: "Ultralight Display"),
        Face(ps: ".PingFangUIDisplayJA-Bold", family: ".PingFang UI JA", style: "Bold Display"),
        Face(ps: ".PingFangUIDisplayJA-Default", family: ".PingFang UI JA", style: "Default Display"),
        Face(ps: ".PingFangUIDisplayJA-Heavy", family: ".PingFang UI JA", style: "Heavy Display"),
        Face(ps: ".PingFangUIDisplayJA-Light", family: ".PingFang UI JA", style: "Light Display"),
        Face(ps: ".PingFangUIDisplayJA-Medium", family: ".PingFang UI JA", style: "Medium Display"),
        Face(ps: ".PingFangUIDisplayJA-Regular", family: ".PingFang UI JA", style: "Regular Display"),
        Face(ps: ".PingFangUIDisplayJA-Semibold", family: ".PingFang UI JA", style: "Semibold Display"),
        Face(ps: ".PingFangUIDisplayJA-Thin", family: ".PingFang UI JA", style: "Thin Display"),
        Face(ps: ".PingFangUIDisplayJA-Ultralight", family: ".PingFang UI JA", style: "Ultralight Display"),
        Face(ps: ".PingFangUIDisplayMO-Bold", family: ".PingFang UI MO", style: "Bold Display"),
        Face(ps: ".PingFangUIDisplayMO-Default", family: ".PingFang UI MO", style: "Default Display"),
        Face(ps: ".PingFangUIDisplayMO-Heavy", family: ".PingFang UI MO", style: "Heavy Display"),
        Face(ps: ".PingFangUIDisplayMO-Light", family: ".PingFang UI MO", style: "Light Display"),
        Face(ps: ".PingFangUIDisplayMO-Medium", family: ".PingFang UI MO", style: "Medium Display"),
        Face(ps: ".PingFangUIDisplayMO-Regular", family: ".PingFang UI MO", style: "Regular Display"),
        Face(ps: ".PingFangUIDisplayMO-Semibold", family: ".PingFang UI MO", style: "Semibold Display"),
        Face(ps: ".PingFangUIDisplayMO-Thin", family: ".PingFang UI MO", style: "Thin Display"),
        Face(ps: ".PingFangUIDisplayMO-Ultralight", family: ".PingFang UI MO", style: "Ultralight Display"),
        Face(ps: ".PingFangUIDisplaySC-Bold", family: ".PingFang UI SC", style: "Bold Display"),
        Face(ps: ".PingFangUIDisplaySC-Default", family: ".PingFang UI SC", style: "Default Display"),
        Face(ps: ".PingFangUIDisplaySC-Heavy", family: ".PingFang UI SC", style: "Heavy Display"),
        Face(ps: ".PingFangUIDisplaySC-Light", family: ".PingFang UI SC", style: "Light Display"),
        Face(ps: ".PingFangUIDisplaySC-Medium", family: ".PingFang UI SC", style: "Medium Display"),
        Face(ps: ".PingFangUIDisplaySC-Regular", family: ".PingFang UI SC", style: "Regular Display"),
        Face(ps: ".PingFangUIDisplaySC-Semibold", family: ".PingFang UI SC", style: "Semibold Display"),
        Face(ps: ".PingFangUIDisplaySC-Thin", family: ".PingFang UI SC", style: "Thin Display"),
        Face(ps: ".PingFangUIDisplaySC-Ultralight", family: ".PingFang UI SC", style: "Ultralight Display"),
        Face(ps: ".PingFangUIDisplayTC-Bold", family: ".PingFang UI TC", style: "Bold Display"),
        Face(ps: ".PingFangUIDisplayTC-Default", family: ".PingFang UI TC", style: "Default Display"),
        Face(ps: ".PingFangUIDisplayTC-Heavy", family: ".PingFang UI TC", style: "Heavy Display"),
        Face(ps: ".PingFangUIDisplayTC-Light", family: ".PingFang UI TC", style: "Light Display"),
        Face(ps: ".PingFangUIDisplayTC-Medium", family: ".PingFang UI TC", style: "Medium Display"),
        Face(ps: ".PingFangUIDisplayTC-Regular", family: ".PingFang UI TC", style: "Regular Display"),
        Face(ps: ".PingFangUIDisplayTC-Semibold", family: ".PingFang UI TC", style: "Semibold Display"),
        Face(ps: ".PingFangUIDisplayTC-Thin", family: ".PingFang UI TC", style: "Thin Display"),
        Face(ps: ".PingFangUIDisplayTC-Ultralight", family: ".PingFang UI TC", style: "Ultralight Display"),
        Face(ps: ".PingFangUITextHK-Bold", family: ".PingFang UI HK", style: "Bold Text"),
        Face(ps: ".PingFangUITextHK-Default", family: ".PingFang UI HK", style: "Default Text"),
        Face(ps: ".PingFangUITextHK-Heavy", family: ".PingFang UI HK", style: "Heavy Text"),
        Face(ps: ".PingFangUITextHK-Light", family: ".PingFang UI HK", style: "Light Text"),
        Face(ps: ".PingFangUITextHK-Medium", family: ".PingFang UI HK", style: "Medium Text"),
        Face(ps: ".PingFangUITextHK-Regular", family: ".PingFang UI HK", style: "Regular Text"),
        Face(ps: ".PingFangUITextHK-Semibold", family: ".PingFang UI HK", style: "Semibold Text"),
        Face(ps: ".PingFangUITextHK-Thin", family: ".PingFang UI HK", style: "Thin Text"),
        Face(ps: ".PingFangUITextHK-Ultralight", family: ".PingFang UI HK", style: "Ultralight Text"),
        Face(ps: ".PingFangUITextJA-Bold", family: ".PingFang UI JA", style: "Bold Text"),
        Face(ps: ".PingFangUITextJA-Default", family: ".PingFang UI JA", style: "Default Text"),
        Face(ps: ".PingFangUITextJA-Heavy", family: ".PingFang UI JA", style: "Heavy Text"),
        Face(ps: ".PingFangUITextJA-Light", family: ".PingFang UI JA", style: "Light Text"),
        Face(ps: ".PingFangUITextJA-Medium", family: ".PingFang UI JA", style: "Medium Text"),
        Face(ps: ".PingFangUITextJA-Regular", family: ".PingFang UI JA", style: "Regular Text"),
        Face(ps: ".PingFangUITextJA-Semibold", family: ".PingFang UI JA", style: "Semibold Text"),
        Face(ps: ".PingFangUITextJA-Thin", family: ".PingFang UI JA", style: "Thin Text"),
        Face(ps: ".PingFangUITextJA-Ultralight", family: ".PingFang UI JA", style: "Ultralight Text"),
        Face(ps: ".PingFangUITextMO-Bold", family: ".PingFang UI MO", style: "Bold Text"),
        Face(ps: ".PingFangUITextMO-Default", family: ".PingFang UI MO", style: "Default Text"),
        Face(ps: ".PingFangUITextMO-Heavy", family: ".PingFang UI MO", style: "Heavy Text"),
        Face(ps: ".PingFangUITextMO-Light", family: ".PingFang UI MO", style: "Light Text"),
        Face(ps: ".PingFangUITextMO-Medium", family: ".PingFang UI MO", style: "Medium Text"),
        Face(ps: ".PingFangUITextMO-Regular", family: ".PingFang UI MO", style: "Regular Text"),
        Face(ps: ".PingFangUITextMO-Semibold", family: ".PingFang UI MO", style: "Semibold Text"),
        Face(ps: ".PingFangUITextMO-Thin", family: ".PingFang UI MO", style: "Thin Text"),
        Face(ps: ".PingFangUITextMO-Ultralight", family: ".PingFang UI MO", style: "Ultralight Text"),
        Face(ps: ".PingFangUITextSC-Bold", family: ".PingFang UI SC", style: "Bold Text"),
        Face(ps: ".PingFangUITextSC-Default", family: ".PingFang UI SC", style: "Default Text"),
        Face(ps: ".PingFangUITextSC-Heavy", family: ".PingFang UI SC", style: "Heavy Text"),
        Face(ps: ".PingFangUITextSC-Light", family: ".PingFang UI SC", style: "Light Text"),
        Face(ps: ".PingFangUITextSC-Medium", family: ".PingFang UI SC", style: "Medium Text"),
        Face(ps: ".PingFangUITextSC-Regular", family: ".PingFang UI SC", style: "Regular Text"),
        Face(ps: ".PingFangUITextSC-Semibold", family: ".PingFang UI SC", style: "Semibold Text"),
        Face(ps: ".PingFangUITextSC-Thin", family: ".PingFang UI SC", style: "Thin Text"),
        Face(ps: ".PingFangUITextSC-Ultralight", family: ".PingFang UI SC", style: "Ultralight Text"),
        Face(ps: ".PingFangUITextTC-Bold", family: ".PingFang UI TC", style: "Bold Text"),
        Face(ps: ".PingFangUITextTC-Default", family: ".PingFang UI TC", style: "Default Text"),
        Face(ps: ".PingFangUITextTC-Heavy", family: ".PingFang UI TC", style: "Heavy Text"),
        Face(ps: ".PingFangUITextTC-Light", family: ".PingFang UI TC", style: "Light Text"),
        Face(ps: ".PingFangUITextTC-Medium", family: ".PingFang UI TC", style: "Medium Text"),
        Face(ps: ".PingFangUITextTC-Regular", family: ".PingFang UI TC", style: "Regular Text"),
        Face(ps: ".PingFangUITextTC-Semibold", family: ".PingFang UI TC", style: "Semibold Text"),
        Face(ps: ".PingFangUITextTC-Thin", family: ".PingFang UI TC", style: "Thin Text"),
        Face(ps: ".PingFangUITextTC-Ultralight", family: ".PingFang UI TC", style: "Ultralight Text"),
        Face(ps: ".PingFangUIWatchDisplayHK-Bold", family: ".PingFang UI Watch HK", style: "Bold Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Default", family: ".PingFang UI Watch HK", style: "Default Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Heavy", family: ".PingFang UI Watch HK", style: "Heavy Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Light", family: ".PingFang UI Watch HK", style: "Light Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Medium", family: ".PingFang UI Watch HK", style: "Medium Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Regular", family: ".PingFang UI Watch HK", style: "Regular Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Semibold", family: ".PingFang UI Watch HK", style: "Semibold Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Thin", family: ".PingFang UI Watch HK", style: "Thin Display"),
        Face(ps: ".PingFangUIWatchDisplayHK-Ultralight", family: ".PingFang UI Watch HK", style: "Ultralight Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Bold", family: ".PingFang UI Watch JA", style: "Bold Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Default", family: ".PingFang UI Watch JA", style: "Default Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Heavy", family: ".PingFang UI Watch JA", style: "Heavy Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Light", family: ".PingFang UI Watch JA", style: "Light Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Medium", family: ".PingFang UI Watch JA", style: "Medium Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Regular", family: ".PingFang UI Watch JA", style: "Regular Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Semibold", family: ".PingFang UI Watch JA", style: "Semibold Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Thin", family: ".PingFang UI Watch JA", style: "Thin Display"),
        Face(ps: ".PingFangUIWatchDisplayJA-Ultralight", family: ".PingFang UI Watch JA", style: "Ultralight Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Bold", family: ".PingFang UI Watch MO", style: "Bold Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Default", family: ".PingFang UI Watch MO", style: "Default Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Heavy", family: ".PingFang UI Watch MO", style: "Heavy Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Light", family: ".PingFang UI Watch MO", style: "Light Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Medium", family: ".PingFang UI Watch MO", style: "Medium Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Regular", family: ".PingFang UI Watch MO", style: "Regular Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Semibold", family: ".PingFang UI Watch MO", style: "Semibold Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Thin", family: ".PingFang UI Watch MO", style: "Thin Display"),
        Face(ps: ".PingFangUIWatchDisplayMO-Ultralight", family: ".PingFang UI Watch MO", style: "Ultralight Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Bold", family: ".PingFang UI Watch SC", style: "Bold Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Default", family: ".PingFang UI Watch SC", style: "Default Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Heavy", family: ".PingFang UI Watch SC", style: "Heavy Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Light", family: ".PingFang UI Watch SC", style: "Light Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Medium", family: ".PingFang UI Watch SC", style: "Medium Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Regular", family: ".PingFang UI Watch SC", style: "Regular Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Semibold", family: ".PingFang UI Watch SC", style: "Semibold Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Thin", family: ".PingFang UI Watch SC", style: "Thin Display"),
        Face(ps: ".PingFangUIWatchDisplaySC-Ultralight", family: ".PingFang UI Watch SC", style: "Ultralight Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Bold", family: ".PingFang UI Watch TC", style: "Bold Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Default", family: ".PingFang UI Watch TC", style: "Default Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Heavy", family: ".PingFang UI Watch TC", style: "Heavy Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Light", family: ".PingFang UI Watch TC", style: "Light Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Medium", family: ".PingFang UI Watch TC", style: "Medium Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Regular", family: ".PingFang UI Watch TC", style: "Regular Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Semibold", family: ".PingFang UI Watch TC", style: "Semibold Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Thin", family: ".PingFang UI Watch TC", style: "Thin Display"),
        Face(ps: ".PingFangUIWatchDisplayTC-Ultralight", family: ".PingFang UI Watch TC", style: "Ultralight Display"),
        Face(ps: ".PingFangUIWatchTextHK-Bold", family: ".PingFang UI Watch HK", style: "Bold Text"),
        Face(ps: ".PingFangUIWatchTextHK-Default", family: ".PingFang UI Watch HK", style: "Default Text"),
        Face(ps: ".PingFangUIWatchTextHK-Heavy", family: ".PingFang UI Watch HK", style: "Heavy Text"),
        Face(ps: ".PingFangUIWatchTextHK-Light", family: ".PingFang UI Watch HK", style: "Light Text"),
        Face(ps: ".PingFangUIWatchTextHK-Medium", family: ".PingFang UI Watch HK", style: "Medium Text"),
        Face(ps: ".PingFangUIWatchTextHK-Regular", family: ".PingFang UI Watch HK", style: "Regular Text"),
        Face(ps: ".PingFangUIWatchTextHK-Semibold", family: ".PingFang UI Watch HK", style: "Semibold Text"),
        Face(ps: ".PingFangUIWatchTextHK-Thin", family: ".PingFang UI Watch HK", style: "Thin Text"),
        Face(ps: ".PingFangUIWatchTextHK-Ultralight", family: ".PingFang UI Watch HK", style: "Ultralight Text"),
        Face(ps: ".PingFangUIWatchTextJA-Bold", family: ".PingFang UI Watch JA", style: "Bold Text"),
        Face(ps: ".PingFangUIWatchTextJA-Default", family: ".PingFang UI Watch JA", style: "Default Text"),
        Face(ps: ".PingFangUIWatchTextJA-Heavy", family: ".PingFang UI Watch JA", style: "Heavy Text"),
        Face(ps: ".PingFangUIWatchTextJA-Light", family: ".PingFang UI Watch JA", style: "Light Text"),
        Face(ps: ".PingFangUIWatchTextJA-Medium", family: ".PingFang UI Watch JA", style: "Medium Text"),
        Face(ps: ".PingFangUIWatchTextJA-Regular", family: ".PingFang UI Watch JA", style: "Regular Text"),
        Face(ps: ".PingFangUIWatchTextJA-Semibold", family: ".PingFang UI Watch JA", style: "Semibold Text"),
        Face(ps: ".PingFangUIWatchTextJA-Thin", family: ".PingFang UI Watch JA", style: "Thin Text"),
        Face(ps: ".PingFangUIWatchTextJA-Ultralight", family: ".PingFang UI Watch JA", style: "Ultralight Text"),
        Face(ps: ".PingFangUIWatchTextMO-Bold", family: ".PingFang UI Watch MO", style: "Bold Text"),
        Face(ps: ".PingFangUIWatchTextMO-Default", family: ".PingFang UI Watch MO", style: "Default Text"),
        Face(ps: ".PingFangUIWatchTextMO-Heavy", family: ".PingFang UI Watch MO", style: "Heavy Text"),
        Face(ps: ".PingFangUIWatchTextMO-Light", family: ".PingFang UI Watch MO", style: "Light Text"),
        Face(ps: ".PingFangUIWatchTextMO-Medium", family: ".PingFang UI Watch MO", style: "Medium Text"),
        Face(ps: ".PingFangUIWatchTextMO-Regular", family: ".PingFang UI Watch MO", style: "Regular Text"),
        Face(ps: ".PingFangUIWatchTextMO-Semibold", family: ".PingFang UI Watch MO", style: "Semibold Text"),
        Face(ps: ".PingFangUIWatchTextMO-Thin", family: ".PingFang UI Watch MO", style: "Thin Text"),
        Face(ps: ".PingFangUIWatchTextMO-Ultralight", family: ".PingFang UI Watch MO", style: "Ultralight Text"),
        Face(ps: ".PingFangUIWatchTextSC-Bold", family: ".PingFang UI Watch SC", style: "Bold Text"),
        Face(ps: ".PingFangUIWatchTextSC-Default", family: ".PingFang UI Watch SC", style: "Default Text"),
        Face(ps: ".PingFangUIWatchTextSC-Heavy", family: ".PingFang UI Watch SC", style: "Heavy Text"),
        Face(ps: ".PingFangUIWatchTextSC-Light", family: ".PingFang UI Watch SC", style: "Light Text"),
        Face(ps: ".PingFangUIWatchTextSC-Medium", family: ".PingFang UI Watch SC", style: "Medium Text"),
        Face(ps: ".PingFangUIWatchTextSC-Regular", family: ".PingFang UI Watch SC", style: "Regular Text"),
        Face(ps: ".PingFangUIWatchTextSC-Semibold", family: ".PingFang UI Watch SC", style: "Semibold Text"),
        Face(ps: ".PingFangUIWatchTextSC-Thin", family: ".PingFang UI Watch SC", style: "Thin Text"),
        Face(ps: ".PingFangUIWatchTextSC-Ultralight", family: ".PingFang UI Watch SC", style: "Ultralight Text"),
        Face(ps: ".PingFangUIWatchTextTC-Bold", family: ".PingFang UI Watch TC", style: "Bold Text"),
        Face(ps: ".PingFangUIWatchTextTC-Default", family: ".PingFang UI Watch TC", style: "Default Text"),
        Face(ps: ".PingFangUIWatchTextTC-Heavy", family: ".PingFang UI Watch TC", style: "Heavy Text"),
        Face(ps: ".PingFangUIWatchTextTC-Light", family: ".PingFang UI Watch TC", style: "Light Text"),
        Face(ps: ".PingFangUIWatchTextTC-Medium", family: ".PingFang UI Watch TC", style: "Medium Text"),
        Face(ps: ".PingFangUIWatchTextTC-Regular", family: ".PingFang UI Watch TC", style: "Regular Text"),
        Face(ps: ".PingFangUIWatchTextTC-Semibold", family: ".PingFang UI Watch TC", style: "Semibold Text"),
        Face(ps: ".PingFangUIWatchTextTC-Thin", family: ".PingFang UI Watch TC", style: "Thin Text"),
        Face(ps: ".PingFangUIWatchTextTC-Ultralight", family: ".PingFang UI Watch TC", style: "Ultralight Text"),
        Face(ps: ".PingFangWatchHK-Bold", family: ".PingFang Watch HK", style: "Bold"),
        Face(ps: ".PingFangWatchHK-Heavy", family: ".PingFang Watch HK", style: "Heavy"),
        Face(ps: ".PingFangWatchHK-Light", family: ".PingFang Watch HK", style: "Light"),
        Face(ps: ".PingFangWatchHK-Medium", family: ".PingFang Watch HK", style: "Medium"),
        Face(ps: ".PingFangWatchHK-Regular", family: ".PingFang Watch HK", style: "Regular"),
        Face(ps: ".PingFangWatchHK-Semibold", family: ".PingFang Watch HK", style: "Semibold"),
        Face(ps: ".PingFangWatchHK-Thin", family: ".PingFang Watch HK", style: "Thin"),
        Face(ps: ".PingFangWatchHK-Ultralight", family: ".PingFang Watch HK", style: "Ultralight"),
        Face(ps: ".PingFangWatchMO-Bold", family: ".PingFang Watch MO", style: "Bold"),
        Face(ps: ".PingFangWatchMO-Heavy", family: ".PingFang Watch MO", style: "Heavy"),
        Face(ps: ".PingFangWatchMO-Light", family: ".PingFang Watch MO", style: "Light"),
        Face(ps: ".PingFangWatchMO-Medium", family: ".PingFang Watch MO", style: "Medium"),
        Face(ps: ".PingFangWatchMO-Regular", family: ".PingFang Watch MO", style: "Regular"),
        Face(ps: ".PingFangWatchMO-Semibold", family: ".PingFang Watch MO", style: "Semibold"),
        Face(ps: ".PingFangWatchMO-Thin", family: ".PingFang Watch MO", style: "Thin"),
        Face(ps: ".PingFangWatchMO-Ultralight", family: ".PingFang Watch MO", style: "Ultralight"),
        Face(ps: ".PingFangWatchSC-Bold", family: ".PingFang Watch SC", style: "Bold"),
        Face(ps: ".PingFangWatchSC-Heavy", family: ".PingFang Watch SC", style: "Heavy"),
        Face(ps: ".PingFangWatchSC-Light", family: ".PingFang Watch SC", style: "Light"),
        Face(ps: ".PingFangWatchSC-Medium", family: ".PingFang Watch SC", style: "Medium"),
        Face(ps: ".PingFangWatchSC-Regular", family: ".PingFang Watch SC", style: "Regular"),
        Face(ps: ".PingFangWatchSC-Semibold", family: ".PingFang Watch SC", style: "Semibold"),
        Face(ps: ".PingFangWatchSC-Thin", family: ".PingFang Watch SC", style: "Thin"),
        Face(ps: ".PingFangWatchSC-Ultralight", family: ".PingFang Watch SC", style: "Ultralight"),
        Face(ps: ".PingFangWatchTC-Bold", family: ".PingFang Watch TC", style: "Bold"),
        Face(ps: ".PingFangWatchTC-Heavy", family: ".PingFang Watch TC", style: "Heavy"),
        Face(ps: ".PingFangWatchTC-Light", family: ".PingFang Watch TC", style: "Light"),
        Face(ps: ".PingFangWatchTC-Medium", family: ".PingFang Watch TC", style: "Medium"),
        Face(ps: ".PingFangWatchTC-Regular", family: ".PingFang Watch TC", style: "Regular"),
        Face(ps: ".PingFangWatchTC-Semibold", family: ".PingFang Watch TC", style: "Semibold"),
        Face(ps: ".PingFangWatchTC-Thin", family: ".PingFang Watch TC", style: "Thin"),
        Face(ps: ".PingFangWatchTC-Ultralight", family: ".PingFang Watch TC", style: "Ultralight"),
        Face(ps: "PingFangHK-Light", family: "PingFang HK", style: "Light"),
        Face(ps: "PingFangHK-Medium", family: "PingFang HK", style: "Medium"),
        Face(ps: "PingFangHK-Regular", family: "PingFang HK", style: "Regular"),
        Face(ps: "PingFangHK-Semibold", family: "PingFang HK", style: "Semibold"),
        Face(ps: "PingFangHK-Thin", family: "PingFang HK", style: "Thin"),
        Face(ps: "PingFangHK-Ultralight", family: "PingFang HK", style: "Ultralight"),
        Face(ps: "PingFangMO-Light", family: "PingFang MO", style: "Light"),
        Face(ps: "PingFangMO-Medium", family: "PingFang MO", style: "Medium"),
        Face(ps: "PingFangMO-Regular", family: "PingFang MO", style: "Regular"),
        Face(ps: "PingFangMO-Semibold", family: "PingFang MO", style: "Semibold"),
        Face(ps: "PingFangMO-Thin", family: "PingFang MO", style: "Thin"),
        Face(ps: "PingFangMO-Ultralight", family: "PingFang MO", style: "Ultralight"),
        Face(ps: "PingFangSC-Light", family: "PingFang SC", style: "Light"),
        Face(ps: "PingFangSC-Medium", family: "PingFang SC", style: "Medium"),
        Face(ps: "PingFangSC-Regular", family: "PingFang SC", style: "Regular"),
        Face(ps: "PingFangSC-Semibold", family: "PingFang SC", style: "Semibold"),
        Face(ps: "PingFangSC-Thin", family: "PingFang SC", style: "Thin"),
        Face(ps: "PingFangSC-Ultralight", family: "PingFang SC", style: "Ultralight"),
        Face(ps: "PingFangTC-Light", family: "PingFang TC", style: "Light"),
        Face(ps: "PingFangTC-Medium", family: "PingFang TC", style: "Medium"),
        Face(ps: "PingFangTC-Regular", family: "PingFang TC", style: "Regular"),
        Face(ps: "PingFangTC-Semibold", family: "PingFang TC", style: "Semibold"),
        Face(ps: "PingFangTC-Thin", family: "PingFang TC", style: "Thin"),
        Face(ps: "PingFangTC-Ultralight", family: "PingFang TC", style: "Ultralight"),
    ]

    private static func be16(_ b: [UInt8], _ o: Int) -> UInt16 {
        (UInt16(b[o]) << 8) | UInt16(b[o + 1])
    }
    private static func be32(_ b: [UInt8], _ o: Int) -> UInt32 {
        (UInt32(b[o]) << 24) | (UInt32(b[o + 1]) << 16) | (UInt32(b[o + 2]) << 8) | UInt32(b[o + 3])
    }
    private static func put16(_ a: inout [UInt8], _ v: UInt16) {
        a.append(UInt8((v >> 8) & 0xff)); a.append(UInt8(v & 0xff))
    }
    private static func put32(_ a: inout [UInt8], _ v: UInt32) {
        a.append(UInt8((v >> 24) & 0xff)); a.append(UInt8((v >> 16) & 0xff))
        a.append(UInt8((v >> 8) & 0xff)); a.append(UInt8(v & 0xff))
    }
    private static func checksum(_ d: [UInt8]) -> UInt32 {
        var sum: UInt32 = 0
        var i = 0
        while i < d.count {
            var w: UInt32 = 0
            for j in 0..<4 {
                let k = i + j
                w = (w << 8) | UInt32(k < d.count ? d[k] : 0)
            }
            sum = sum &+ w
            i += 4
        }
        return sum
    }

    private static func nameTable(_ f: Face) -> [UInt8] {
        let full = (f.family + " " + f.style).trimmingCharacters(in: .whitespaces)
        let vals: [(UInt16, String)] = [
            (1, f.family), (2, f.style), (3, f.ps + ";lara"), (4, full),
            (6, f.ps), (16, f.family), (17, f.style),
        ]
        var recs: [(UInt16, UInt16, UInt16, UInt16, UInt16, UInt16)] = []
        var strings: [UInt8] = []
        for (nid, str) in vals {
            if let d = str.data(using: .utf16BigEndian) {
                let b = [UInt8](d)
                recs.append((3, 1, 0x409, nid, UInt16(b.count), UInt16(strings.count)))
                strings += b
            }
            if let d = str.data(using: .macOSRoman) ?? str.data(using: .ascii) {
                let b = [UInt8](d)
                recs.append((1, 0, 0, nid, UInt16(b.count), UInt16(strings.count)))
                strings += b
            }
        }
        recs.sort { l, r in
            if l.0 != r.0 { return l.0 < r.0 }
            if l.1 != r.1 { return l.1 < r.1 }
            if l.2 != r.2 { return l.2 < r.2 }
            if l.3 != r.3 { return l.3 < r.3 }
            return l.5 < r.5
        }
        let n = recs.count
        var out: [UInt8] = []
        out.reserveCapacity(6 + 12 * n + strings.count)
        put16(&out, 0); put16(&out, UInt16(n)); put16(&out, UInt16(6 + 12 * n))
        for r in recs {
            put16(&out, r.0); put16(&out, r.1); put16(&out, r.2); put16(&out, r.3); put16(&out, r.4); put16(&out, r.5)
        }
        out += strings
        return out
    }

    /// Build a TTC from any single-face TTF/OTF (or the first face of a TTC).
    static func build(from data: Data) -> Data? {
        // Add missing whitespace codepoints (NBSP / U+202F / en-em spaces / U+3000)
        // to the source cmap before assembling the TTC, so imported fonts don't
        // show tofu squares for spaces.
        let patched = FontCmapPatcher.patchFont(data) ?? data
        let src = [UInt8](patched)
        guard src.count >= 12 else { return nil }
        var base = 0
        if src[0] == 0x74 && src[1] == 0x74 && src[2] == 0x63 && src[3] == 0x66 { // ttcf
            guard src.count >= 16 else { return nil }
            base = Int(be32(src, 12))
        }
        guard base >= 0, base + 12 <= src.count else { return nil }
        let sfnt = Array(src[base..<base + 4])
        let numTables = Int(be16(src, base + 4))
        guard numTables > 0, base + 12 + numTables * 16 <= src.count else { return nil }
        var tabs: [(tag: [UInt8], data: [UInt8])] = []
        tabs.reserveCapacity(numTables)
        for i in 0..<numTables {
            let p = base + 12 + i * 16
            let tag = Array(src[p..<p + 4])
            let off = Int(be32(src, p + 8))
            let len = Int(be32(src, p + 12))
            guard off >= 0, len >= 0, off + len <= src.count else { return nil }
            if tag == [0x6e, 0x61, 0x6d, 0x65] { continue } // name
            tabs.append((tag, Array(src[off..<off + len])))
        }
        tabs.sort { $0.tag.lexicographicallyPrecedes($1.tag) }

        let N = faces.count
        let ntags = tabs.count + 1
        let recSize = 12 + 16 * ntags
        let hdrLen = 12 + 4 * N
        var cur = UInt32(hdrLen + recSize * N)
        var sharedOff: [UInt32] = []
        sharedOff.reserveCapacity(tabs.count)
        for t in tabs {
            sharedOff.append(cur)
            cur &+= UInt32(t.data.count)
        }
        var nameTables: [[UInt8]] = []
        nameTables.reserveCapacity(N)
        var nameOff: [UInt32] = []
        for f in faces {
            let nt = nameTable(f)
            nameTables.append(nt)
            nameOff.append(cur)
            cur &+= UInt32(nt.count)
        }
        var out: [UInt8] = []
        out.reserveCapacity(Int(cur))
        out += [0x74, 0x74, 0x63, 0x66]
        put32(&out, 0x00010000)
        put32(&out, UInt32(N))
        for i in 0..<N { put32(&out, UInt32(hdrLen + i * recSize)) }

        var power = 1
        var entrySelector = 0
        while power * 2 <= ntags { power *= 2; entrySelector += 1 }
        let searchRange = power * 16
        let rangeShift = ntags * 16 - searchRange

        for i in 0..<N {
            out += sfnt
            put16(&out, UInt16(ntags))
            put16(&out, UInt16(searchRange))
            put16(&out, UInt16(entrySelector))
            put16(&out, UInt16(rangeShift))
            var entries: [(tag: [UInt8], cs: UInt32, off: UInt32, len: UInt32)] = []
            entries.reserveCapacity(ntags)
            for (k, t) in tabs.enumerated() {
                entries.append((t.tag, checksum(t.data), sharedOff[k], UInt32(t.data.count)))
            }
            let nt = nameTables[i]
            entries.append(([0x6e, 0x61, 0x6d, 0x65], checksum(nt), nameOff[i], UInt32(nt.count)))
            entries.sort { $0.tag.lexicographicallyPrecedes($1.tag) }
            for e in entries {
                out += e.tag
                put32(&out, e.cs)
                put32(&out, e.off)
                put32(&out, e.len)
            }
        }
        for t in tabs { out += t.data }
        for nt in nameTables { out += nt }
        return Data(out)
    }
}
