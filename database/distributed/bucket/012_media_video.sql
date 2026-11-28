CREATE FUNCTION queue_bucket_video_cleanup() RETURNS trigger LANGUAGE plpgsql SET search_path=public AS $$
BEGIN
 IF OLD.video_url LIKE '/media/videos/%' AND (TG_OP='DELETE' OR NEW.video_url IS DISTINCT FROM OLD.video_url) THEN
  INSERT INTO media_deletions(url_path) VALUES(OLD.video_url)
   ON CONFLICT(url_path) DO UPDATE SET status='pending',available_at=now(),processed_at=NULL,last_error_code=NULL;
 END IF;
 RETURN COALESCE(NEW,OLD);
END $$;
CREATE TRIGGER bucket_video_cleanup AFTER UPDATE OF video_url OR DELETE ON product
 FOR EACH ROW EXECUTE FUNCTION queue_bucket_video_cleanup();
