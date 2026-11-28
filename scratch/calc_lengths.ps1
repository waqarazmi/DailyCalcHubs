$strings = [ordered]@{
    'Travel Hub Current Title' = 'Travel Booking Calculator — Flights, Hotels & Trip Expense Budget Tools'
    'Travel Hub Current Meta' = 'Free travel booking calculators to plan flight ticket budgets, compare airline baggage fees, estimate hotel occupancy taxes, and split vacation expenses with zero ads.'
    'Travel Hub Proposed Meta' = 'Calculate flight costs, hotel taxes, hidden booking fees, and split vacation expenses. Free, ad-free travel calculators with instant multi-currency estimates.'
    'Split Current Title' = 'Travel Expense Splitter — Group Vacation & Trip Bill Settlement Calculator'
    'Split Current Meta' = 'Split travel and vacation expenses with group members. Calculate unequal splits, track individual payments, and balance shared trip debts fairly and instantly.'
    'Salary Hub Current Title' = 'Saudi Salary Calculator — Net Pay, GOSI, EOSB & Expat Gratuity Estimator'
    'Salary Hub Current Meta' = 'Calculate Saudi net monthly salary, employee and employer GOSI deductions, End of Service Benefits (EOSB), and annual increment impact under Saudi Labor Law.'
    'EOSB Current Title' = 'Saudi EOSB Gratuity Calculator: End of Service Labor Law Guide'
    'EOSB Current Meta' = 'Calculate End-of-Service Benefits (EOSB) accurately under Saudi Labor Law Article 84 and 85. Accurate gratuity calculation with resignation and termination rules.'
    'SAR to INR Current Title' = 'SAR to INR Reference Rate & Remittance Calculator | DailyCalcHubs'
    'SAR to INR Current Meta' = 'Convert Saudi Riyal (SAR) to Indian Rupee (INR) with daily reference exchange rates. Compare bank and digital wallet transfer fees with estimated IMPS payout values.'
    'Fuel Cost Current Title' = 'Fuel Cost Calculator — Gas & Trip Travel Expense Estimator'
    'Fuel Cost Proposed Title' = 'Fuel Cost Calculator — Trip Petrol & Mileage Estimator (SAR)'
    'Fuel Cost Current Meta' = 'Calculate trip fuel costs, gas mileage, and travel expenses. Support for liters, gallons, kilometers, and miles. Free online fuel budget calculator.'
    'Fuel Cost Proposed Meta' = 'Calculate trip petrol costs, fuel consumption (L/100km & MPG), and travel expenses. Includes Saudi Aramco retail rates (91/95/Diesel) and currency conversion.'
    'Salary Increment Current Title' = 'Saudi Salary Increment Calculator — Percentage & Fixed Raise Simulator'
    'Salary Increment Current Meta' = 'Simulate salary increments and annual pay raises in Saudi Arabia. Calculate percentage and fixed SAR salary adjustments with updated GOSI and EOSB projections.'
    'Salary Increment Proposed Meta' = 'Simulate your annual pay raise in Saudi Arabia. Calculate percentage and fixed SAR adjustments with updated net salary, GOSI, and EOSB projections.'
    'Remittance Fee Current Title' = 'Saudi Remittance Fee Calculator: Bank vs App Cost Comparison'
    'Remittance Fee Current Meta' = 'Compare money transfer fees and exchange rate markups from Saudi Arabia. Calculate STC Pay, Urpay, and bank remittance costs including 15% VAT and hidden fees.'
    'Remittance Fee Proposed Meta' = 'Compare Saudi money transfer fees and exchange rate markups. Calculate STC Pay, Urpay, and bank costs including 15% ZATCA VAT and estimated payout value.'
}

foreach ($k in $strings.Keys) {
    [Console]::WriteLine('{0,-35} : {1,3} chars', $k, $strings[$k].Length)
}
