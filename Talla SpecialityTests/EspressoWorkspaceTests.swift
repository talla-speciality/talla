import Foundation
import Testing
@testable import Talla_Speciality

struct EspressoWorkspaceTests {
    @Test func flowTelemetryRequiresConnectedFiniteScaleData() {
        #expect(espressoFlowTelemetrySample(elapsedSeconds: 4, scaleConnected: false, flowGramsPerSecond: 1.2) == nil)
        #expect(espressoFlowTelemetrySample(elapsedSeconds: 4, scaleConnected: true, flowGramsPerSecond: .infinity) == nil)
        let sample = espressoFlowTelemetrySample(elapsedSeconds: -1, scaleConnected: true, flowGramsPerSecond: -2)
        #expect(sample?.elapsedSeconds == 0)
        #expect(sample?.value == 0)
    }

    @Test func scaleCatalogIncludesTheNewVariaAkuModels() {
        let varia = EspressoMachineIntegration.catalog.first { $0.id == "varia-aku" }
        #expect(varia?.name == "Varia AKU Pro / Mini / Micro")
        #expect(varia?.supportedStreams.contains(.flow) == true)
        #expect(varia?.accessMode == .readOnly)
    }

    @Test func scaleCatalogIncludesPublicProtocolAdapters() {
        let ids = Set(EspressoMachineIntegration.catalog.map(\.id))
        #expect(ids.contains("felicita-arc-parallel-incline"))
        #expect(ids.contains("decent-scale"))
        #expect(ids.contains("bluetooth-weight-scale-service"))
        #expect(EspressoMachineIntegration.catalog.filter { $0.supportLevel == .publicBLEProtocol }.allSatisfy { $0.accessMode == .readOnly })
    }

    @Test func acaiaCatalogSeparatesSdkAndNewPyxisBlackSupport() {
        let pyxisEntry = EspressoMachineIntegration.catalog.first { $0.id == "acaia-pyxis" }
        let umbraEntry = EspressoMachineIntegration.catalog.first { $0.id == "acaia-umbra-duo" }
        let pyxisBlack = EspressoMachineIntegration.catalog.first { $0.id == "acaia-pyxis-black" }
        #expect(pyxisEntry?.supportLevel == .officialSDK)
        #expect(pyxisEntry?.supportedStreams.contains(.flow) == true)
        #expect(umbraEntry?.name == "Acaia Umbra / Umbra Duo")
        #expect(pyxisBlack?.supportedStreams.isEmpty == true)
        #expect(pyxisBlack?.supportLevel == .manualOnly)
    }

    @Test func acaiaOnyxModelsAreCataloguedAsNewPublicProtocolScales() {
        let ids = Set(EspressoMachineIntegration.catalog.map(\.id))
        #expect(ids.contains("acaia-onyx"))
        #expect(ids.contains("acaia-onyx-pro"))
        #expect(EspressoMachineIntegration.catalog.filter { $0.id.hasPrefix("acaia-onyx") }.allSatisfy { $0.supportLevel == .publicBLEProtocol && $0.supportedStreams.contains(.flow) })
    }

    @Test func espressoRatioUsesDoseAndYield() {
        var shot = EspressoShot()
        shot.dose = 18
        shot.yield = 40
        #expect(abs(shot.ratio - (40.0 / 18.0)) < 0.001)
    }

    @Test func positiveEspressoRequiresFourOrFiveStars() {
        var shot = EspressoShot()
        shot.rating = 3
        #expect(!shot.isPositive)
        shot.rating = 4
        #expect(shot.isPositive)
    }

    @Test func espressoAdvisorUsesTasteBeforeTimingAndChangesOneVariable() {
        var shot = EspressoShot()
        shot.taste = "Sour and sharp"
        shot.totalSeconds = 45

        let recommendation = EspressoDialInAdvisor.recommendation(for: [shot])

        #expect(recommendation.title == "Grind finer")
        #expect(recommendation.variable == "grind")
    }

    @Test func espressoAdvisorUsesMeasuredTimingWhenTasteIsUnspecified() {
        var shot = EspressoShot()
        shot.totalSeconds = 18

        let recommendation = EspressoDialInAdvisor.recommendation(for: [shot])

        #expect(recommendation.title == "Grind finer")
        #expect(recommendation.detail.contains("18 seconds"))
    }

    @Test func espressoAdvisorKeepsPositiveShotStable() {
        var shot = EspressoShot()
        shot.rating = 4
        shot.taste = "Bitter"

        #expect(EspressoDialInAdvisor.recommendation(for: [shot]).variable == "none")
    }

    @Test func espressoDefaultsMatchBaseRecipe() {
        let shot = EspressoShot()
        #expect(shot.dose == 18)
        #expect(shot.yield == 36)
        #expect(shot.temperature == 93)
        #expect(shot.firstDripSeconds == 8)
    }

    @Test func extractionYieldUsesDoseBeverageMassAndTDS() {
        let extraction = EspressoExtractionMath.extractionYieldPercent(
            doseGrams: 18,
            beverageYieldGrams: 36,
            tdsPercent: 9
        )
        #expect(extraction == 18)
    }

    @Test func extractionYieldRejectsInvalidMeasurements() {
        #expect(EspressoExtractionMath.extractionYieldPercent(doseGrams: 0, beverageYieldGrams: 36, tdsPercent: 9) == nil)
        #expect(EspressoExtractionMath.extractionYieldPercent(doseGrams: 18, beverageYieldGrams: 36, tdsPercent: -1) == nil)
    }

    @Test func referenceOverlaySeparatesAndSortsSensorStreams() {
        let samples = [
            EspressoTelemetrySample(elapsedSeconds: 2, kind: .flow, value: 1.8),
            EspressoTelemetrySample(elapsedSeconds: 1, kind: .pressure, value: 8.5),
            EspressoTelemetrySample(elapsedSeconds: 3, kind: .temperature, value: 92),
            EspressoTelemetrySample(elapsedSeconds: 0, kind: .pressure, value: 2)
        ]
        let overlay = EspressoReferenceOverlay(samples: samples)
        #expect(overlay.pressure.map(\.elapsedSeconds) == [0, 1])
        #expect(overlay.flow.count == 1)
        #expect(overlay.temperature.first?.value == 92)
    }

    @Test func machineControlIsExplicitlyCapabilityGated() {
        let readOnly = EspressoMachineIntegration.examples[0]
        let controlled = EspressoMachineIntegration.catalog.first(where: { $0.id == "linea-mini" })!
        #expect(readOnly.accessMode == .readOnly)
        #expect(controlled.accessMode == .officialControl)
        #expect(readOnly.supportedStreams.contains(.flow))
        #expect(EspressoMachineIntegration.catalog.contains { $0.id == "decent-de1" && $0.supportedStreams.contains(.pressure) })
        #expect(EspressoMachineIntegration.catalog.contains { $0.id == "home-connect-coffee" && $0.supportLevel == .officialCloudAPI })
        #expect(!EspressoMachineControlPolicy.allows(.startShot, integration: controlled, adapter: nil))
        let adapter = EspressoMachineAdapterDescriptor(id: "approved", integrationID: controlled.id, officialApprovalReference: "vendor-ticket-1", allowsControl: true)
        #expect(EspressoMachineControlPolicy.allows(.startShot, integration: controlled, adapter: adapter))
    }
}
