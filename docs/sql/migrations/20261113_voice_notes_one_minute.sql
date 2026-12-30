begin;

alter table public.dashboard_voice_notes
  drop constraint dashboard_voice_notes_duration_ms_check,
  add constraint dashboard_voice_notes_duration_ms_check
    check (duration_ms between 1 and 60000),
  drop constraint dashboard_voice_notes_waveform_check,
  add constraint dashboard_voice_notes_waveform_check
    check (jsonb_typeof(waveform) = 'array' and jsonb_array_length(waveform) <= 600);

update storage.buckets
set file_size_limit = 1930000
where id = 'dashboard-voice-notes';

commit;
