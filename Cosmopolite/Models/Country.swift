//
//  country.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 05/11/2026.
//

import Foundation

struct Country: Identifiable, Decodable {
    let code: String
    let name: String
    
    var id: String { code }
}
