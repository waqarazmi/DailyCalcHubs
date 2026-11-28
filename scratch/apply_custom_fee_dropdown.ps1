$filePath = "saudi-remittance-calculator\remittance-fee\index.html"
$content = [System.IO.File]::ReadAllText($filePath, [System.Text.Encoding]::UTF8)

# Target 1: The native select HTML
$targetHtmlRegex = '(?s)<div class="form-group">\s*<label class="form-label" for="feeChannel">Remittance Channel / Method:</label>\s*<div class="input-with-addons">\s*<div class="input-addon-badge"><i class="fas fa-building-columns" style="color:#0284c7;"></i> METHOD</div>\s*<select id="feeChannel" class="calc-input select-currency-addon" onchange="recalcFee\(\)">\s*<option value="wallet_zero" selected>Promotional Digital Wallet \(e\.g\. Barq - 0 SAR Fee\)</option>\s*<option value="wallet_standard">Standard Digital Wallet \(e\.g\. urpay - 10 SAR Fee \+ 15% VAT\)</option>\s*<option value="bank_app">Commercial Bank App / STC Pay / Enjaz \(15 SAR Fee \+ 15% VAT\)</option>\s*<option value="branch_counter">Physical Exchange Counter \(25 SAR Fee \+ 15% VAT\)</option>\s*<option value="express_cash">Express Cash Counter \(Western Union / MoneyGram - 25 SAR Fee \+ 15% VAT\)</option>\s*</select>\s*</div>\s*</div>'

$replacementHtml = @"
        <div class="form-group">
          <label class="form-label" id="feeChannelLabel" for="feeChannelTrigger">Remittance Channel / Method:</label>
          <div class="input-with-addons custom-fee-dropdown-wrap" id="feeDropdownWrap">
            <div class="input-addon-badge" aria-hidden="true"><i class="fas fa-building-columns" style="color:#0284c7;"></i> METHOD</div>
            
            <select id="feeChannel" class="sr-only-fee-select" tabindex="-1" aria-hidden="true" onchange="recalcFee()">
              <option value="wallet_zero" selected>Promotional Digital Wallet (e.g. Barq - 0 SAR Fee)</option>
              <option value="wallet_standard">Standard Digital Wallet (e.g. urpay - 10 SAR Fee + 15% VAT)</option>
              <option value="bank_app">Commercial Bank App / STC Pay / Enjaz (15 SAR Fee + 15% VAT)</option>
              <option value="branch_counter">Physical Exchange Counter (25 SAR Fee + 15% VAT)</option>
              <option value="express_cash">Express Cash Counter (Western Union / MoneyGram - 25 SAR Fee + 15% VAT)</option>
            </select>

            <button type="button"
                    id="feeChannelTrigger"
                    class="custom-fee-trigger"
                    role="combobox"
                    aria-haspopup="listbox"
                    aria-expanded="false"
                    aria-controls="feeChannelListbox"
                    aria-labelledby="feeChannelLabel feeChannelTriggerText"
                    aria-activedescendant="feeOpt-wallet_zero">
              <span id="feeChannelTriggerText" class="custom-fee-trigger-text">Promotional Digital Wallet (e.g. Barq - 0 SAR Fee)</span>
              <span class="custom-fee-trigger-arrow" aria-hidden="true"><i class="fas fa-chevron-down"></i></span>
            </button>

            <ul id="feeChannelListbox"
                class="custom-fee-menu"
                role="listbox"
                aria-labelledby="feeChannelLabel"
                tabindex="-1">
              <li id="feeOpt-wallet_zero" class="custom-fee-option selected" role="option" aria-selected="true" data-value="wallet_zero">
                <span class="custom-fee-option-text">Promotional Digital Wallet (e.g. Barq - 0 SAR Fee)</span>
                <span class="custom-fee-check" aria-hidden="true"><i class="fas fa-check"></i></span>
              </li>
              <li id="feeOpt-wallet_standard" class="custom-fee-option" role="option" aria-selected="false" data-value="wallet_standard">
                <span class="custom-fee-option-text">Standard Digital Wallet (e.g. urpay - 10 SAR Fee + 15% VAT)</span>
                <span class="custom-fee-check" aria-hidden="true"><i class="fas fa-check"></i></span>
              </li>
              <li id="feeOpt-bank_app" class="custom-fee-option" role="option" aria-selected="false" data-value="bank_app">
                <span class="custom-fee-option-text">Commercial Bank App / STC Pay / Enjaz (15 SAR Fee + 15% VAT)</span>
                <span class="custom-fee-check" aria-hidden="true"><i class="fas fa-check"></i></span>
              </li>
              <li id="feeOpt-branch_counter" class="custom-fee-option" role="option" aria-selected="false" data-value="branch_counter">
                <span class="custom-fee-option-text">Physical Exchange Counter (25 SAR Fee + 15% VAT)</span>
                <span class="custom-fee-check" aria-hidden="true"><i class="fas fa-check"></i></span>
              </li>
              <li id="feeOpt-express_cash" class="custom-fee-option" role="option" aria-selected="false" data-value="express_cash">
                <span class="custom-fee-option-text">Express Cash Counter (Western Union / MoneyGram - 25 SAR Fee + 15% VAT)</span>
                <span class="custom-fee-check" aria-hidden="true"><i class="fas fa-check"></i></span>
              </li>
            </ul>
          </div>
        </div>
"@

if ($content -match $targetHtmlRegex) {
    Write-Output "Found target HTML block. Replacing..."
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, $targetHtmlRegex, $replacementHtml)
} else {
    Write-Error "Target HTML block NOT found!"
    exit 1
}

# Target 2: Script initialization
$targetScriptRegex = '(?s)document\.addEventListener\(''DOMContentLoaded'', \(\) => \{\s*document\.getElementById\(''feeAmount''\)\.addEventListener\(''input'', recalcFee\);\s*recalcFee\(\);\s*\}\);'

$replacementScript = @"
    function initCustomFeeDropdown() {
      const wrap = document.getElementById('feeDropdownWrap');
      const trigger = document.getElementById('feeChannelTrigger');
      const triggerText = document.getElementById('feeChannelTriggerText');
      const listbox = document.getElementById('feeChannelListbox');
      const nativeSelect = document.getElementById('feeChannel');
      if (!wrap || !trigger || !triggerText || !listbox || !nativeSelect) return;

      const options = Array.from(listbox.querySelectorAll('.custom-fee-option'));
      let focusedIndex = -1;
      let typeaheadBuffer = '';
      let typeaheadTimeout = null;

      function isOpen() {
        return wrap.classList.contains('is-open');
      }

      function openDropdown() {
        if (isOpen()) return;
        wrap.classList.add('is-open');
        trigger.setAttribute('aria-expanded', 'true');
        const selectedOpt = options.find(opt => opt.getAttribute('data-value') === nativeSelect.value);
        focusedIndex = selectedOpt ? options.indexOf(selectedOpt) : 0;
        updateFocusedOption(focusedIndex);
      }

      function closeDropdown(focusTrigger = true) {
        if (!isOpen()) return;
        wrap.classList.remove('is-open');
        trigger.setAttribute('aria-expanded', 'false');
        options.forEach(opt => opt.classList.remove('active-focused'));
        if (focusTrigger) {
          trigger.focus();
        }
      }

      function updateFocusedOption(index) {
        if (index < 0) index = 0;
        if (index >= options.length) index = options.length - 1;
        focusedIndex = index;
        options.forEach((opt, i) => {
          if (i === index) {
            opt.classList.add('active-focused');
            trigger.setAttribute('aria-activedescendant', opt.id);
            opt.scrollIntoView({ block: 'nearest' });
          } else {
            opt.classList.remove('active-focused');
          }
        });
      }

      function selectOption(val, triggerChange = true) {
        nativeSelect.value = val;
        options.forEach(opt => {
          const isSelected = opt.getAttribute('data-value') === val;
          opt.classList.toggle('selected', isSelected);
          opt.setAttribute('aria-selected', isSelected ? 'true' : 'false');
          if (isSelected) {
            const textSpan = opt.querySelector('.custom-fee-option-text');
            triggerText.textContent = textSpan ? textSpan.textContent.trim() : opt.textContent.trim();
            trigger.setAttribute('aria-activedescendant', opt.id);
          }
        });
        if (triggerChange) {
          nativeSelect.dispatchEvent(new Event('change', { bubbles: true }));
        }
      }

      // Sync initial state
      selectOption(nativeSelect.value, false);

      // Trigger click
      trigger.addEventListener('click', (e) => {
        e.preventDefault();
        if (isOpen()) {
          closeDropdown(true);
        } else {
          openDropdown();
        }
      });

      // Option click
      options.forEach((opt, idx) => {
        opt.addEventListener('click', (e) => {
          e.stopPropagation();
          const val = opt.getAttribute('data-value');
          selectOption(val, true);
          closeDropdown(true);
        });
        opt.addEventListener('mouseenter', () => {
          updateFocusedOption(idx);
        });
      });

      // Document click outside
      document.addEventListener('click', (e) => {
        if (!wrap.contains(e.target)) {
          closeDropdown(false);
        }
      });

      // Keyboard navigation on trigger
      trigger.addEventListener('keydown', (e) => {
        if (e.key === 'ArrowDown') {
          e.preventDefault();
          if (!isOpen()) {
            openDropdown();
          } else {
            updateFocusedOption(focusedIndex + 1);
          }
        } else if (e.key === 'ArrowUp') {
          e.preventDefault();
          if (!isOpen()) {
            openDropdown();
          } else {
            updateFocusedOption(focusedIndex - 1);
          }
        } else if (e.key === 'Home') {
          if (isOpen()) {
            e.preventDefault();
            updateFocusedOption(0);
          }
        } else if (e.key === 'End') {
          if (isOpen()) {
            e.preventDefault();
            updateFocusedOption(options.length - 1);
          }
        } else if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          if (!isOpen()) {
            openDropdown();
          } else if (focusedIndex >= 0 && focusedIndex < options.length) {
            const val = options[focusedIndex].getAttribute('data-value');
            selectOption(val, true);
            closeDropdown(true);
          }
        } else if (e.key === 'Escape') {
          if (isOpen()) {
            e.preventDefault();
            closeDropdown(true);
          }
        } else if (e.key === 'Tab') {
          if (isOpen()) {
            closeDropdown(false);
          }
        } else if (e.key.length === 1 && !e.ctrlKey && !e.metaKey && !e.altKey) {
          // Type-ahead search
          clearTimeout(typeaheadTimeout);
          typeaheadBuffer += e.key.toLowerCase();
          typeaheadTimeout = setTimeout(() => { typeaheadBuffer = ''; }, 600);

          const matchedIndex = options.findIndex(opt => {
            const text = opt.textContent.trim().toLowerCase();
            return text.startsWith(typeaheadBuffer) || text.includes(typeaheadBuffer);
          });
          if (matchedIndex !== -1) {
            if (!isOpen()) openDropdown();
            updateFocusedOption(matchedIndex);
          }
        }
      });

      // Sync if nativeSelect changed externally
      nativeSelect.addEventListener('change', () => {
        const currentVal = nativeSelect.value;
        const selectedOpt = options.find(opt => opt.getAttribute('data-value') === currentVal);
        if (selectedOpt && !selectedOpt.classList.contains('selected')) {
          selectOption(currentVal, false);
        }
      });
    }

    document.addEventListener('DOMContentLoaded', () => {
      initCustomFeeDropdown();
      document.getElementById('feeAmount').addEventListener('input', recalcFee);
      recalcFee();
    });
"@

if ($content -match $targetScriptRegex) {
    Write-Output "Found target script block. Replacing..."
    $content = [System.Text.RegularExpressions.Regex]::Replace($content, $targetScriptRegex, $replacementScript)
} else {
    Write-Error "Target script block NOT found!"
    exit 1
}

# Write out UTF8 without BOM
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($filePath, $content, $utf8NoBom)
Write-Output "SUCCESS: Custom Fee Dropdown markup and JS applied."
