//
//  Log.swift
//  PY-Surf
//
//  Log diagnosis (dibaca lewat Console.app atau `log stream`).
//  Hanya kejadian teknis unduhan/navigasi; tidak mencatat isi halaman.
//
//  Melihat log:
//    log stream --style compact --predicate 'subsystem == "id.pysurf.app"'
//

import os

enum Log {
    static let download = Logger(subsystem: "id.pysurf.app", category: "download")
    static let navigation = Logger(subsystem: "id.pysurf.app", category: "navigation")
}
