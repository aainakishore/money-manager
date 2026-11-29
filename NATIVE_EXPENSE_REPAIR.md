# Native expense repair

- Existing Xcode project files are modified in place; no target membership changes.
- Import accepts Photos and PDFs from Files; embedded text first and Vision OCR on nearly empty PDF pages. Mixed text/image PDF pages may still require manual correction. All extraction is local.
- Review merchant, date, amount, item names, pack count, line totals and category before saving. Date confirmation is mandatory on new imports.
- Order details allow correction or confirmed deletion. Reviewed expense writes are atomic and publish only after persistence succeeds. Unreadable existing encrypted transaction files are not replaced.
- Insights show repeated products across stores, ordered by date, with measured kg/L/pc units. Exact normalized names only; unknown pack sizes are labeled, not silently treated as measured. Old incorrect dates and prices require manual review.
- Native Mac Catalyst/macOS build support, retailer-specific tables, encrypted export upgrade, and cross-device synchronization remain separate work.
- Verify on iPhone through Xcode with existing bundle ID; do not uninstall existing app. Try a text PDF, scanned PDF, rotated photo, manual expense, edit/delete, restart, and repeated cross-retailer purchases.
