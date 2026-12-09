//
//  DeleteExternalUserUseCase.swift
//  ADAXIntegra
//
//  Created by Eduardo Hernández Alonso on 07/12/26.
//

import Foundation

protocol DeleteExternalUserUseCaseProtocol {
  func deleteExternalUser(for userId: String) async throws
}

class DeleteExternalUserUseCase: DeleteExternalUserUseCaseProtocol {
  let dataRepository: ExternalProfileRepository

  init(dataRepository: ExternalProfileRepository) {
    self.dataRepository = dataRepository
  }

  func deleteExternalUser(for userId: String) async throws {
    try await dataRepository.deleteExternalUser(for: userId)
  }
}
