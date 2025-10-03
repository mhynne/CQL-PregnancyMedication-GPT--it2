# MedicationSafetyPregnancy.cql — Best-Practice Refinements

Reference: CQL Formatting and Usage Wiki — https://github.com/cqframework/CQL-Formatting-and-Usage-Wiki

This note documents refinements already applied to `input/cql/MedicationSafetyPregnancy.cql` and additional recommended improvements aligned with common CQL best practices.

## Summary of the Library
- Purpose: If the patient is pregnant and a requested medication has a known risk classification, return the medication with risk classification and advice.
- Model: FHIR R4; Includes: `FHIRHelpers`, `FHIRCommon`.
- Key outputs: `PregnancyMedicationAdvisories` (list of { medication, classification, advice }).

## Improvements already applied
1) Null-safety and reuse helpers
   - Added `HasCoding(CodeableConcept, system, code)` to centralize code checks and guard nulls.
   - Added `MedicationDisplay(CodeableConcept)` to consistently produce a medication display string.

2) Pregnancy detection robustness
   - Filtered `Observation.status` to { final, amended, corrected }.
   - Implemented `LatestPregnancyObservation` using an explicit tuple with a sort key (deterministic latest selection).

3) MedicationRequest filtering
   - Filtered by `status = 'active'` and `intent = 'order'`.

4) Output stability
   - Used `distinct` over the flattened advisories to avoid duplicates.

5) Compile stability
   - Ensured `FHIRCommon.cql` has a valid header and include, and used an include without version to avoid resolution issues.

## Additional recommended refinements (optional)

### A. Centralize common operations
- Introduce a small helper for effective period handling to avoid repeating choice-type logic:

```cql
// Normalize effective[x] and return the end; safe if effective is missing
define function EffectiveEnd(o Observation):
  end of FHIRCommon.ToInterval(o.effective)
```

Then in latest selection you can do:

```cql
define "LatestPregnancyObservation":
  First(
    "PregnancyObservations" O
      return Tuple{ obs: O, eff: EffectiveEnd(O) }
      sort by eff desc
  ).obs
```

### B. Prefer SNOMED display for medication names
- Improve `MedicationDisplay` to prefer SNOMED coding display if available (then fallback):

```cql
define function MedicationDisplay(cc FHIR.CodeableConcept):
  if cc is null then null
  else
    let snomed: First(cc.coding C where C.system.value = 'http://snomed.info/sct')
    return Coalesce(
      cc.text.value,
      snomed.display.value,
      (First(cc.coding)).display.value,
      (First(cc.coding)).code.value
    )
```

### C. RiskFor: structured fallback and extensibility
- Keep mapping logic simple in-prototype, but structure it to support ATC fallback if present in data:

```cql
define function RiskFor(c System.Code):
  case
    when c is null then null
    // Primary: SNOMED matches
    when c.system = 'http://snomed.info/sct' then
      case
        when c.code = '774424007' then Tuple{ classification: '1. Unlikely – high certainty', advice: 'Ingen holdepunkter for fosterskade' }
        // ...other SNOMED mappings...
        else null
      end
    // Secondary: ATC matches (if your MedicationRequest carries ATC codings)
    when c.system = 'http://www.whocc.no/atc' then
      case
        // Example placeholder if you add ATC support later
        // when c.code = 'N02BE01' then Tuple{ classification: '1...', advice: '...' }
        else null
      end
    else null
  end
```

For long-term scalability, consider externalizing the mapping to:
- A separate library that returns mapping tuples, or
- Parameters (passed by the host), or
- Terminology artifacts (CodeSystem/ValueSet + ConceptMap), depending on your content governance.

### D. ValueSet membership (when available)
- If you can publish ValueSets for pregnancy confirmation and/or covered medicines, you may prefer membership checks:

```cql
valueset "Pregnancy Status LOINC": 'http://example.org/fhir/ValueSet/preg-status-loinc'
valueset "Pregnant SNOMED": 'http://example.org/fhir/ValueSet/pregnant-snomed'

define "PregnancyObservations":
  [Observation] O
    where O.status.value in { 'final', 'amended', 'corrected' }
      and O.code in "Pregnancy Status LOINC"
      and O.value is FHIR.CodeableConcept
      and FHIRHelpers.ToConcept(O.value as FHIR.CodeableConcept) in "Pregnant SNOMED"
```

This simplifies code if ValueSets are maintained elsewhere.

### E. Documentation pass
- Add one-line comments to top-level expressions describing clinical intent and edge-case stance.
- Include a short header comment mapping outputs to consumer expectations (e.g., CDS or Measure).

## Edge cases to keep in mind
- Multiple pregnancy observations: the “latest” selection resolves conflicts.
- Medication as Reference (not present in this dataset): would require a lookup of `Medication.code`.
- Multiple codings per medication: `RiskFor` gets all and returns advisories for any that map.
- Missing display/text: handled by `MedicationDisplay` fallback.

## Validation suggestions
- If available, run cql-to-elm conversion and a small engine evaluation over 2–3 patient folders.
- Add a minimal smoke test (host) to assert: pregnant + cytarabine => returns risk 5; pregnant + acetylcystein => returns risk 1.

## Notes
- The current implementation is intentionally simple and self-contained to meet the prototype’s requirements. If this grows, prefer terminology-driven approaches and/or separate libraries for mapping to keep logic tidy and maintainable.
