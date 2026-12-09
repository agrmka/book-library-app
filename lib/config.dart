/// Where the real library lives (Phase 2).
///
/// These two values are PUBLIC by design (they are inside every copy of the
/// app). The rules in supabase/001_catalogue.sql decide what anyone can do.
/// The secret R2 keys live only in Supabase secrets, never here.
const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://gtpxhugdadjvcwxxbkkc.supabase.co');
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_qaUD_Z48lo_3HspK17Idvw_Y2Z5uwou',
);

/// Use the online library when the key is set; otherwise the built-in samples.
const useOnlineLibrary = supabasePublishableKey != '';
