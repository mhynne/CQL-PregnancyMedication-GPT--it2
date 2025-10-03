# F11 Guide Prompt — Pregnancy Medication Safety (CQL + FHIR R4)

This plan outlines the step-by-step approach to implement CQL logic that advises on medication use during pregnancy, compliant with HL7 CQL 1.5 and the FHIR R4 CQL IG.

## Scope and Goal
- Detect if the patient is pregnant.
- If pregnant, check requested medications against a risk mapping.
- Return per-medication: risk classification and advice.

## Standards
- CQL 1.5: https://cql.hl7.org/
- FHIR R4 CQL IG: https://hl7.org/fhir/uv/cql/2025Jan/

## Inputs
- Test FHIR resources in `input/tests/MedicationSafetyRules/**` (Patient, Observation, MedicationRequest).
- ValueSets (canonical):
  - Medicines: `http://example.org/fhir/ValueSet/medicines`
  - Risk classification: `http://example.org/fhir/ValueSet/risk-classification`
- Mapping source: `DatasetMedication/Testsett 1 term-ref-risk.xml` (SNOMED/ATC → risk + advice).

## Deliverables
- `input/cql/MedicationSafetyPregnancy.cql` — primary library with comments.
- Reuse `input/cql/FHIRHelpers.cql` and `FHIRCommon.cql` (already present).

## Plan (Phased)

1) Review sample data (Observations/MedicationRequests)
- Confirm pregnancy Observation coding pattern (code, system, value, effective date).
- Confirm medication coding in MedicationRequest.medication[x] (CodeableConcept vs Reference), likely SNOMED or ATC as per dataset.
- Note any deviations per patient folders.

2) CQL Library Skeleton
- library MedicationSafetyPregnancy version '1.0.0'
- using FHIR version '4.0.1'
- include FHIRHelpers, FHIRCommon
- declare ValueSets with canonical URLs
- parameters (optional): Measurement period or Today; default to Now() for recency

3) Pregnancy Detection
- Define `PregnancyObservations` from [Observation: code in pregnancy code set].
- Consider common pregnancy LOINC codes or test data-specific codes; constrain by value to true/pregnant.
- Define `IsPregnant` boolean as existence of a current/active pregnancy observation.
- Edge cases: multiple observations, dated observations (most recent wins), missing values.

4) Medication Retrieval
- Pull active MedicationRequests for the patient.
- If `medicationCodeableConcept` present, inspect coding (SNOMED CT or ATC). Prefer SNOMED from dataset; fall back to ATC.
- Filter to medicines included in medicines ValueSet, if available.

5) Risk Mapping Logic
- Hardcode an initial mapping from `Testsett 1 term-ref-risk.xml` for provided entries (subset in dataset). For each code, capture:
  - SNOMED CT code
  - Substance (display)
  - Risk classification (string)
  - Advice (string)
- Represent mapping via CQL `codesystems`, `codes`, and a `define function RiskFor(code)` returning a tuple { classification, advice } when matched by code (by system and code value). Prefer SNOMED; allow matching ATC where SNOMED missing.

6) Output Composition
- If `IsPregnant` is true, return for each matched MedicationRequest a structured element:
  - medication: display or code
  - classification
  - advice
- Otherwise return an empty list.

7) Documentation and Comments
- Provide comprehensive inline comments for each expression per requirement.

8) Validation
- Manual syntax pass for CQL 1.5.
- If tooling is unavailable, keep constructs simple and standard.

## Contract (I/O)
- Inputs: FHIR R4 bundles with Patient, Observation, MedicationRequest
- Output: CQL expression `PregnancyMedicationAdvisories` returning a list of {medication, classification, advice}
- Error modes: No pregnancy observation → empty; MedicationRequest without supported coding → ignored; No mapping → ignored.

## Edge Cases to Handle
- Multiple pregnancy observations; use most recent true/positive.
- Medication as Reference to Medication resource (not present in dataset, but guarded).
- Duplicate codings (SNOMED + ATC) — match either.
- Missing displays; derive from coding where possible.

## Next Step
- Inspect 1–2 patient folders to confirm code systems and values, then implement the skeleton library.
