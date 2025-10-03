Act as a HL7 CQL (Clinical Quality Language) expert with extensive experience in HL7 FHIR. I need to implement simple logic for decision support for medication use during pregnancy using CQL with FHIR.

## Objective
If a patient is pregnant and a medication with a risk classification is requested, the logic should provide the advice associated with the drug and the risk classification.

## Key Requirements

### 1. CQL Standards Compliance
- Follow HL7 CQL 1.5 specification: https://cql.hl7.org/
- Use FHIR R4 implementation guide for CQL: https://hl7.org/fhir/uv/cql/2025Jan/

### 2. CQL Library Requirements
- Link to valuesets using canonical URLs: `http://example.org/fhir/ValueSet/medicines` and `http://example.org/fhir/ValueSet/risk-classification`
- Map medications to risk classifications based on `@Testsett 1 term-ref-risk.xml`
- The CQL should, based on the information in the FHIR resources for the testpatients in folder tests/MedicationSafetyRules
  - identify if the patient is pregnant 
  - identify if the patient is using a medication with a risk classification
  - display the risk classification if the patient is both pregnant and are using medication(s) with a risk classification 
  - display the advice if the patient is both pregnant and are using medication(s) with a risk classification 
    Example: A patient with observation pregnant and a medicationRequest with medication Acetylcystein should display risk classification 1. Unlikely – high certainty, and "advice": Ingen holdepunkter for fosterskade.

## Output Requirements
1. Think step by step and save the plan for generating the code in "F11GuidePrompt" in Prompts folder
2. Perform one step at the time and let me evaluate the result
3. Save CQL files in input/cql folder  
4. Include comprehensive comments explaining logic

## Success Criteria
- All CQL files compile without errors
