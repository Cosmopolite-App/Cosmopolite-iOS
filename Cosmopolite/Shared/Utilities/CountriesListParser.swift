//
//  CountriesListParser.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 12/11/2026.
//

import Foundation

enum CountriesListParser {
    static func loadCountries() throws -> [Country] {
        guard let url = Bundle.main.url(forResource: "countries", withExtension: "json")
        else {
            throw CountriesParserError.fileNotFound
        }
        
        let data = try Data(contentsOf: url)
        
        return try JSONDecoder().decode([Country].self, from: data)
    }
}

enum CountriesParserError: Error {
    case fileNotFound
}
