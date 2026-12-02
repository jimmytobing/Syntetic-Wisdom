# Lightning App WDE — Wisdom Discovery Engine

- **Nama developer app:** `WDE_Workspace`; label **WDE - Wisdom Discovery Engine**.
- **Jenis:** Lightning Experience / Standard Navigation, desktop.
- **Lingkup deploy:** hanya 1 `CustomApplication` + 12 `CustomTab`; tanpa perubahan Flow, object, data, Apex, atau izin profil.
- **Manifest:** `manifest/wde-lightning-workspace-68.xml`; API v68.0.

## Navigasi

1. Home (standard)
2. `Sermon_Source__c` (tab sudah ada di org)
3. `Transcript_Job__c`
4. `WDE_Batch_Run__c`
5. `Sermon_Segment__c` (tab sudah ada di org)
6. `WDE_Audio_QA_Claim__c`
7. `WDE_QA_Release__c`
8. `Wisdom_Concept__c`
9. `Wisdom_Concept_Evidence__c` (tab sudah ada di org)
10. `Wisdom_Relation__c`
11. `Wisdom_Insight__c`
12. `Wisdom_Insight_Concept__c`
13. `WDE_Audience_Need__c`
14. `WDE_Audience_Signal__c`
15. `WDE_Audience_Trend__c`
16. `WDE_Content_Plan__c`

## Rekonsiliasi org (2026-12-02)

Perbandingan metadata `force-app/main/default/objects` dengan `EntityDefinition` di org `hdbsf` menunjukkan **15 object tersedia** dari 16 folder object. `WDE_Batch_Run_Create_Object__c` **tidak ditemukan di org**, sehingga tidak dimasukkan ke navigasi; object tidak dibuat dalam deployment ini. Tiga tab sudah ada dan dipertahankan: `Sermon_Source__c`, `Sermon_Segment__c`, `Wisdom_Concept_Evidence__c`. Detail API: https://github.com/jimmytobing/Syntetic-Wisdom/issues/82#issuecomment-7339676022

## Akses

Tab tidak memberikan CRUD/FLS tambahan. Visibilitas aplikasi dan object mengikuti profil/permission set pengguna. Bila aplikasi belum muncul di App Launcher, periksa assignment profil dan permission tab melalui Setup → App Manager.

Gateway chat: https://github.com/bfipbf/WDE/issues/24
