# Web expense repair

This branch targets the GitHub Pages PWA (iPhone Safari/Home Screen and Mac browser), not the native Swift target.

- Review imported merchant/date, item name, quantity, line total and category; manual expense and edit existing expenses.
- OCR uses pinned browser Tesseract.js assets from public CDNs; text and scanned PDFs are processed on-device. Network is needed for first use. PDF OCR currently falls back on near-empty page text; mixed text/image pages and HEIC can still require manual transcription.
- Product comparison uses exact normalized product names and compatible units. Historical dates stored as Today or month/day without year need manual correction. Product aliases and retailer-specific GST tables remain follow-up work. Missing unit size is flagged rather than treated as a measured unit.
- Old records are not automatically re-parsed; correct inaccurate values in Orders. Export or back up records before deployment. Local device storage is not synchronized.
- Browser verification required: PDF text, scanned PDF, JPEG, same-product history, iPhone standalone, Mac desktop.
- Run npm test and npm run build. GitHub Pages publishes on main only.
