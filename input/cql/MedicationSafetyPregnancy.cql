library MedicationSafetyPregnancy version '1.0.0'

/*
  Medication Safety during Pregnancy — CQL Library (Skeleton)
  Purpose: If a patient is pregnant and a requested medication has a risk classification,
           provide the related risk classification and medication-specific advice.

  Standards:
  - CQL 1.5: https://cql.hl7.org/
  - FHIR R4 CQL IG: https://hl7.org/fhir/uv/cql/2025Jan/

  Notes:
  - This is the skeleton file with placeholders and type-safe stubs.
  - Subsequent steps will implement the logic in the marked sections.
*/

using FHIR version '4.0.1'

include FHIRHelpers version '4.0.1'
include FHIRCommon

codesystem "LOINC": 'http://loinc.org'
codesystem "SNOMEDCT": 'http://snomed.info/sct'

// Required ValueSets (canonicals provided by requirements)
valueset "Medicines": 'http://example.org/fhir/ValueSet/medicines'
valueset "Risk Classification": 'http://example.org/fhir/ValueSet/risk-classification'

// Key codes used for pregnancy determination in test data
code "Pregnancy status": '21006-3' from "LOINC" display 'Pregnancy status'
code "Pregnant": '77386006' from "SNOMEDCT" display 'Pregnant'

context Patient

// Helper: Check if a CodeableConcept has a coding with the given system and code
define function "HasCoding"(cc FHIR.CodeableConcept, system String, code String):
  cc is not null and exists (cc.coding C where C.system.value = system and C.code.value = code)

// Helper: Produce a display string for a medication CodeableConcept
define function "MedicationDisplay"(cc FHIR.CodeableConcept):
  if cc is null then null
  else Coalesce(cc.text.value,
                (First(cc.coding)).display.value,
                (First(cc.coding)).code.value)

// ------------------------------------------------------------
// Pregnancy Detection
// ------------------------------------------------------------
// Select Observations that indicate the patient is currently pregnant, using:
// - LOINC 21006-3 (Pregnancy status) as the Observation.code
// - SNOMED CT 77386006 (Pregnant) as the valueCodeableConcept
// Optionally, this could be refined by recency (e.g., most recent, within X months)
// but for the test data, any presence indicates pregnancy.

define "PregnancyObservations":
  [Observation] O
    where O.status.value in { 'final', 'amended', 'corrected' }
      and "HasCoding"(O.code, 'http://loinc.org', '21006-3')
      and O.value is FHIR.CodeableConcept
      and "HasCoding"(O.value as FHIR.CodeableConcept, 'http://snomed.info/sct', '77386006')

// Prefer the most recent qualifying pregnancy Observation (if multiple exist)
define "LatestPregnancyObservation":
  First(
    "PregnancyObservations" O
      return Tuple{ obs: O, eff: end of FHIRCommon.ToInterval(O.effective) }
      sort by eff desc
  ).obs

// Patient considered pregnant if a qualifying Observation exists (use latest if needed)
define "IsPregnant":
  "LatestPregnancyObservation" is not null

// ------------------------------------------------------------
// Medication Retrieval (skeleton placeholder)
// ------------------------------------------------------------
// Active MedicationRequests filtered to those with a Medication CodeableConcept
// Note: For this dataset, MedicationRequest.medication[x] is CodeableConcept.
// If medication is a Reference in other contexts, additional logic would be needed.

define "ActiveMedicationRequests":
  [MedicationRequest] R
    where R.status.value = 'active'
      and R.intent.value = 'order'
      and R.medication is FHIR.CodeableConcept

// ------------------------------------------------------------
// Risk Mapping (skeleton placeholder)
// ------------------------------------------------------------
// Map SNOMED CT code to a tuple of {classification, advice}.
// Source: DatasetMedication/Testsett 1 term-ref-risk.xml
// Matching uses SNOMED CT codes seen in MedicationRequest.medicationCodeableConcept.

define function "RiskFor"(c System.Code):
  case
    // Abakavir — 772187006 — Risk 4
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '772187006'
      then Tuple{ classification: '4. Potential risk – moderate to high certainty',
                  advice: 'Erfaring med bruk hos gravide er begrenset. Dyreforsøk har vist fosterskadelige effekter. Se G7.1.1 Antivirale midler' }

    // Acetylcystein — 774424007 — Risk 1
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '774424007'
      then Tuple{ classification: '1. Unlikely – high certainty',
                  advice: 'Ingen holdepunkter for fosterskade' }

    // Acetylsalisylsyre — 774656009 — Risk 4 (NSAID note)
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '774656009'
      then Tuple{ classification: '4. Potential risk – moderate to high certainty',
                  advice: 'NSAID: Risiko for fosterskade, føtal nyreskade/oligohydramnion og risiko for ductus arteriosus-lukning nær termin; utvis forsiktighet spesielt sent i svangerskapet.' }

    // Acitretin — 774427000 — Risk 5
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '774427000'
      then Tuple{ classification: '5. Identified risk',
                  advice: 'Gir høy frekvens av misdannelser; må seponeres i god tid (to år) før graviditet pga. lang halveringstid av fosterskadelige metabolitter.' }

    // Cytarabin — 773368003 — Risk 5
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '773368003'
      then Tuple{ classification: '5. Identified risk',
                  advice: 'Cytostatika: Skadelige for fosteret, særlig i 1. trimester; misdannelser, vekstrestriksjon, abort. Ved 2.-3. trimester mindre risiko, men komplikasjoner forekommer.' }

    // Oksytocin — 777037006 — Risk 1
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '777037006'
      then Tuple{ classification: '1. Unlikely – high certainty',
                  advice: 'Ingen kjent risiko' }

    // Caspofungin — 775082006 — Risk 3
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '775082006'
      then Tuple{ classification: '3. Potential risk – low certainty',
                  advice: 'Erfaring med bruk hos gravide mangler' }

    // Cetylpyridin — 775149006 — Risk 2
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '775149006'
      then Tuple{ classification: '2. Unlikely – low certainty',
                  advice: 'Opplysninger mangler; ved lokal bruk antas systemisk absorpsjon å være liten' }

    // Lanreotid — 776474006 — Risk 3
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '776474006'
      then Tuple{ classification: '3. Potential risk – low certainty',
                  advice: 'Opplysninger mangler. Påvirkning av fosteret kan ikke utelukkes pga. hemming av veksthormon.' }

    // Litium — 776554001 — Risk 4
    when c is not null and c.system = 'http://snomed.info/sct' and c.code = '776554001'
      then Tuple{ classification: '4. Potential risk – moderate to high certainty',
                  advice: 'Overhyppighet av misdannelser (hjertedefekter). Risiko lavere enn tidligere antatt (ca. dobling). Unngås i 1. trimester om mulig; individuell vurdering.' }

    else null
  end

// ------------------------------------------------------------
// Final Output (skeleton placeholder)
// ------------------------------------------------------------
// Return one element per medication when the patient is pregnant and the
// medication maps to a risk classification: { medication, classification, advice }
// Building a list by flattening medications and applying RiskFor to each coding.

define "PregnancyMedicationAdvisories":
  if not "IsPregnant" then
    {} as List<Tuple{ medication String, classification String, advice String }>
  else
    distinct flatten(
      "ActiveMedicationRequests" R
        let medCC: (R.medication as FHIR.CodeableConcept),
            medName: "MedicationDisplay"(medCC)
        return medCC.coding C
          let mapped: "RiskFor"(FHIRHelpers.ToCode(C))
          where mapped is not null
          return Tuple{
            medication: medName,
            classification: mapped.classification,
            advice: mapped.advice
          }
    )

/*
Implementation roadmap:
1) Implement PregnancyObservations to select LOINC 21006-3 with value SNOMED 77386006.
2) Implement ActiveMedicationRequests to fetch active MedicationRequest and extract medication codes.
3) Implement RiskFor to return classification/advice per SNOMED code based on the XML mapping.
4) Implement PregnancyMedicationAdvisories to emit one tuple per matched medication when IsPregnant.
*/
