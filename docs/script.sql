--
-- PostgreSQL database dump
--

\restrict wVfqhOW1mfgCAZ4d9jPVeC1qI9PQu9MV8QcVRckEzXpkc7lfBbafS3Za1Oit8hS

-- Dumped from database version 16.15
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

-- Started on 2026-12-01 15:00:20 +07

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 286 (class 1259 OID 17433)
-- Name: bucket_assignment; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_assignment (
    bucket_id integer NOT NULL,
    owner_site_id text NOT NULL,
    ownership_epoch bigint DEFAULT 1 NOT NULL,
    mapping_revision bigint DEFAULT 1 NOT NULL,
    state text DEFAULT 'active'::text NOT NULL,
    CONSTRAINT bucket_assignment_bucket_id_check CHECK (((bucket_id >= 0) AND (bucket_id <= 255))),
    CONSTRAINT bucket_assignment_state_check CHECK ((state = ANY (ARRAY['active'::text, 'moving'::text])))
);


ALTER TABLE public.bucket_assignment OWNER TO bucket_admin;

--
-- TOC entry 288 (class 1259 OID 17465)
-- Name: catalogue_directory; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.catalogue_directory (
    product_id integer NOT NULL,
    seller_id integer NOT NULL,
    bucket_id integer NOT NULL,
    lifecycle text DEFAULT 'pending'::text NOT NULL,
    operation_id uuid NOT NULL,
    request_hash text,
    CONSTRAINT catalogue_directory_lifecycle_check CHECK ((lifecycle = ANY (ARRAY['pending'::text, 'active'::text, 'deleted'::text])))
);


ALTER TABLE public.catalogue_directory OWNER TO bucket_admin;

--
-- TOC entry 284 (class 1259 OID 17404)
-- Name: app_delivery; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.app_delivery (
    event_id bigint NOT NULL,
    target text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    available_at timestamp with time zone DEFAULT now() NOT NULL,
    error_code text,
    CONSTRAINT app_delivery_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'done'::text, 'dead'::text]))),
    CONSTRAINT app_delivery_target_check CHECK ((target = ANY (ARRAY['mongo'::text, 'graph'::text])))
);


ALTER TABLE public.app_delivery OWNER TO bucket_admin;

--
-- TOC entry 283 (class 1259 OID 17395)
-- Name: app_event; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.app_event (
    event_id bigint NOT NULL,
    entity text NOT NULL,
    entity_id integer NOT NULL,
    operation text NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


ALTER TABLE public.app_event OWNER TO bucket_admin;

--
-- TOC entry 282 (class 1259 OID 17394)
-- Name: app_event_event_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.app_event_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.app_event_event_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4359 (class 0 OID 0)
-- Dependencies: 282
-- Name: app_event_event_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.app_event_event_id_seq OWNED BY public.app_event.event_id;


--
-- TOC entry 294 (class 1259 OID 17565)
-- Name: bucket_extension; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_extension (
    name text NOT NULL,
    checksum text NOT NULL
);


ALTER TABLE public.bucket_extension OWNER TO bucket_admin;

--
-- TOC entry 311 (class 1259 OID 44717)
-- Name: bucket_index_release; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_index_release (
    revision text NOT NULL,
    sha256 text NOT NULL,
    base_sha256 text NOT NULL,
    applied_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.bucket_index_release OWNER TO bucket_admin;

--
-- TOC entry 281 (class 1259 OID 17382)
-- Name: bucket_installation; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_installation (
    singleton boolean DEFAULT true NOT NULL,
    instance_id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    site_id text,
    dataset_id text NOT NULL,
    contract_digest text NOT NULL,
    schema_digest text NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    core_instance_id uuid,
    CONSTRAINT bucket_installation_kind_check CHECK ((kind = ANY (ARRAY['core'::text, 'site'::text]))),
    CONSTRAINT bucket_installation_singleton_check CHECK (singleton)
);


ALTER TABLE public.bucket_installation OWNER TO bucket_admin;

--
-- TOC entry 292 (class 1259 OID 17516)
-- Name: bucket_moves; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_moves (
    operation_id uuid NOT NULL,
    bucket_id integer NOT NULL,
    source_site text NOT NULL,
    target_site text NOT NULL,
    old_epoch bigint NOT NULL,
    state text NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.bucket_moves OWNER TO bucket_admin;

--
-- TOC entry 300 (class 1259 OID 17673)
-- Name: bucket_worker_state; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.bucket_worker_state (
    name text NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);


ALTER TABLE public.bucket_worker_state OWNER TO bucket_admin;

--
-- TOC entry 231 (class 1259 OID 16569)
-- Name: category; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.category (
    category_id integer NOT NULL,
    name character varying(100) NOT NULL,
    description text,
    parent_id integer,
    is_active boolean DEFAULT true NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone
);


ALTER TABLE public.category OWNER TO bucket_admin;

--
-- TOC entry 230 (class 1259 OID 16568)
-- Name: category_category_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.category_category_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.category_category_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4367 (class 0 OID 0)
-- Dependencies: 230
-- Name: category_category_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.category_category_id_seq OWNED BY public.category.category_id;


--
-- TOC entry 293 (class 1259 OID 17526)
-- Name: commerce_operation; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.commerce_operation (
    operation_id uuid NOT NULL,
    user_id integer NOT NULL,
    kind text NOT NULL,
    request_hash text NOT NULL,
    state text NOT NULL,
    payload jsonb NOT NULL,
    result jsonb,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.commerce_operation OWNER TO bucket_admin;

--
-- TOC entry 241 (class 1259 OID 16678)
-- Name: contact_info; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.contact_info (
    contact_id integer NOT NULL,
    user_id integer NOT NULL,
    full_name character varying(100) NOT NULL,
    phone_number character varying(15) NOT NULL,
    address character varying(255) NOT NULL,
    province character varying(100),
    district character varying(100),
    ward character varying(100),
    is_default boolean DEFAULT false NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone
);


ALTER TABLE public.contact_info OWNER TO bucket_admin;

--
-- TOC entry 240 (class 1259 OID 16677)
-- Name: contact_info_contact_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.contact_info_contact_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.contact_info_contact_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4371 (class 0 OID 0)
-- Dependencies: 240
-- Name: contact_info_contact_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.contact_info_contact_id_seq OWNED BY public.contact_info.contact_id;


--
-- TOC entry 275 (class 1259 OID 17284)
-- Name: etl_outbox; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.etl_outbox (
    event_id bigint NOT NULL,
    source_table text NOT NULL,
    source_key jsonb NOT NULL,
    entity_type text NOT NULL,
    entity_key jsonb NOT NULL,
    operation text NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    available_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    processed_at timestamp with time zone,
    last_error_code character varying(80),
    last_run_id uuid,
    CONSTRAINT etl_outbox_attempts_check CHECK ((attempts >= 0)),
    CONSTRAINT etl_outbox_entity_type_check CHECK ((entity_type = ANY (ARRAY['product'::text, 'order'::text, 'review'::text, 'system_log'::text, 'violation_log'::text, 'contact'::text]))),
    CONSTRAINT etl_outbox_operation_check CHECK ((operation = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text]))),
    CONSTRAINT etl_outbox_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'done'::text, 'dead'::text])))
);


ALTER TABLE public.etl_outbox OWNER TO bucket_admin;

--
-- TOC entry 274 (class 1259 OID 17283)
-- Name: etl_outbox_event_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.etl_outbox_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.etl_outbox_event_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4374 (class 0 OID 0)
-- Dependencies: 274
-- Name: etl_outbox_event_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.etl_outbox_event_id_seq OWNED BY public.etl_outbox.event_id;


--
-- TOC entry 276 (class 1259 OID 17301)
-- Name: etl_runs; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.etl_runs (
    run_id uuid NOT NULL,
    mode text NOT NULL,
    started_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    ended_at timestamp with time zone,
    status text DEFAULT 'running'::text NOT NULL,
    rows_in bigint DEFAULT 0 NOT NULL,
    rows_out bigint DEFAULT 0 NOT NULL,
    errors integer DEFAULT 0 NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL
);


ALTER TABLE public.etl_runs OWNER TO bucket_admin;

--
-- TOC entry 277 (class 1259 OID 17314)
-- Name: etl_state; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.etl_state (
    name text NOT NULL,
    value jsonb NOT NULL,
    updated_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


ALTER TABLE public.etl_state OWNER TO bucket_admin;

--
-- TOC entry 273 (class 1259 OID 17275)
-- Name: etl_time_origin; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.etl_time_origin (
    source_table text NOT NULL,
    source_key jsonb NOT NULL,
    field_name text NOT NULL,
    source_value timestamp without time zone NOT NULL,
    source_zone text NOT NULL,
    recorded_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);


ALTER TABLE public.etl_time_origin OWNER TO bucket_admin;

--
-- TOC entry 289 (class 1259 OID 17488)
-- Name: global_id_allocator; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.global_id_allocator (
    entity text NOT NULL,
    next_id bigint NOT NULL,
    CONSTRAINT global_id_allocator_next_id_check CHECK ((next_id > 0))
);


ALTER TABLE public.global_id_allocator OWNER TO bucket_admin;

--
-- TOC entry 298 (class 1259 OID 17647)
-- Name: graph_projection_state; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.graph_projection_state (
    singleton boolean DEFAULT true NOT NULL,
    generation integer DEFAULT 1 NOT NULL,
    state text DEFAULT 'active'::text NOT NULL,
    CONSTRAINT graph_projection_state_generation_check CHECK ((generation > 0)),
    CONSTRAINT graph_projection_state_singleton_check CHECK (singleton),
    CONSTRAINT graph_projection_state_state_check CHECK ((state = ANY (ARRAY['active'::text, 'rebuilding'::text])))
);


ALTER TABLE public.graph_projection_state OWNER TO bucket_admin;

--
-- TOC entry 280 (class 1259 OID 17348)
-- Name: media_deletions; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.media_deletions (
    deletion_id bigint NOT NULL,
    url_path text NOT NULL,
    status text DEFAULT 'pending'::text NOT NULL,
    attempts integer DEFAULT 0 NOT NULL,
    available_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    created_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    processed_at timestamp with time zone,
    last_error_code character varying(80),
    CONSTRAINT media_deletions_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'done'::text]))),
    CONSTRAINT media_deletions_url_path_check CHECK ((url_path ~~ '/media/%'::text))
);


ALTER TABLE public.media_deletions OWNER TO bucket_admin;

--
-- TOC entry 279 (class 1259 OID 17347)
-- Name: media_deletions_deletion_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.media_deletions_deletion_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.media_deletions_deletion_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4382 (class 0 OID 0)
-- Dependencies: 279
-- Name: media_deletions_deletion_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.media_deletions_deletion_id_seq OWNED BY public.media_deletions.deletion_id;


--
-- TOC entry 297 (class 1259 OID 17639)
-- Name: migration_import; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.migration_import (
    source_hash text NOT NULL,
    state text NOT NULL,
    started_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.migration_import OWNER TO bucket_admin;

--
-- TOC entry 258 (class 1259 OID 16947)
-- Name: order; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public."order" (
    order_id integer NOT NULL,
    buyer_id integer NOT NULL,
    contact_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    voucher_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    shipping_fee numeric(18,2) DEFAULT 0,
    discount_amount numeric(18,2) DEFAULT 0,
    final_amount numeric(18,2) NOT NULL,
    order_status smallint DEFAULT 0 NOT NULL,
    shipping_address text,
    tracking_number character varying(100),
    notes text,
    is_deleted boolean DEFAULT false NOT NULL,
    operation_id uuid,
    CONSTRAINT order_order_status_check CHECK ((order_status = ANY (ARRAY[0, 1, 2, 3, 4])))
)
PARTITION BY HASH (order_id);


ALTER TABLE public."order" OWNER TO bucket_admin;

--
-- TOC entry 244 (class 1259 OID 16735)
-- Name: order_detail; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_detail (
    order_detail_id integer NOT NULL,
    order_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer NOT NULL,
    price_at_purchase numeric(18,2) NOT NULL,
    subtotal numeric(18,2) NOT NULL,
    product_snapshot jsonb,
    reservation_id uuid,
    CONSTRAINT order_detail_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.order_detail OWNER TO bucket_admin;

--
-- TOC entry 243 (class 1259 OID 16734)
-- Name: order_detail_order_detail_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.order_detail_order_detail_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_detail_order_detail_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4387 (class 0 OID 0)
-- Dependencies: 243
-- Name: order_detail_order_detail_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.order_detail_order_detail_id_seq OWNED BY public.order_detail.order_detail_id;


--
-- TOC entry 296 (class 1259 OID 17602)
-- Name: order_fulfillment; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_fulfillment (
    order_id integer NOT NULL,
    seller_id integer NOT NULL,
    bucket_id integer NOT NULL,
    status smallint DEFAULT 0 NOT NULL,
    CONSTRAINT order_fulfillment_status_check CHECK (((status >= 0) AND (status <= 4)))
);


ALTER TABLE public.order_fulfillment OWNER TO bucket_admin;

--
-- TOC entry 242 (class 1259 OID 16696)
-- Name: order_order_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.order_order_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.order_order_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4390 (class 0 OID 0)
-- Dependencies: 242
-- Name: order_order_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.order_order_id_seq OWNED BY public."order".order_id;


--
-- TOC entry 259 (class 1259 OID 16963)
-- Name: order_h0; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_h0 (
    order_id integer DEFAULT nextval('public.order_order_id_seq'::regclass) NOT NULL,
    buyer_id integer NOT NULL,
    contact_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    voucher_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    shipping_fee numeric(18,2) DEFAULT 0,
    discount_amount numeric(18,2) DEFAULT 0,
    final_amount numeric(18,2) NOT NULL,
    order_status smallint DEFAULT 0 NOT NULL,
    shipping_address text,
    tracking_number character varying(100),
    notes text,
    is_deleted boolean DEFAULT false NOT NULL,
    operation_id uuid,
    CONSTRAINT order_order_status_check CHECK ((order_status = ANY (ARRAY[0, 1, 2, 3, 4])))
);


ALTER TABLE public.order_h0 OWNER TO bucket_admin;

--
-- TOC entry 260 (class 1259 OID 16981)
-- Name: order_h1; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_h1 (
    order_id integer DEFAULT nextval('public.order_order_id_seq'::regclass) NOT NULL,
    buyer_id integer NOT NULL,
    contact_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    voucher_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    shipping_fee numeric(18,2) DEFAULT 0,
    discount_amount numeric(18,2) DEFAULT 0,
    final_amount numeric(18,2) NOT NULL,
    order_status smallint DEFAULT 0 NOT NULL,
    shipping_address text,
    tracking_number character varying(100),
    notes text,
    is_deleted boolean DEFAULT false NOT NULL,
    operation_id uuid,
    CONSTRAINT order_order_status_check CHECK ((order_status = ANY (ARRAY[0, 1, 2, 3, 4])))
);


ALTER TABLE public.order_h1 OWNER TO bucket_admin;

--
-- TOC entry 261 (class 1259 OID 16999)
-- Name: order_h2; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_h2 (
    order_id integer DEFAULT nextval('public.order_order_id_seq'::regclass) NOT NULL,
    buyer_id integer NOT NULL,
    contact_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    voucher_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    shipping_fee numeric(18,2) DEFAULT 0,
    discount_amount numeric(18,2) DEFAULT 0,
    final_amount numeric(18,2) NOT NULL,
    order_status smallint DEFAULT 0 NOT NULL,
    shipping_address text,
    tracking_number character varying(100),
    notes text,
    is_deleted boolean DEFAULT false NOT NULL,
    operation_id uuid,
    CONSTRAINT order_order_status_check CHECK ((order_status = ANY (ARRAY[0, 1, 2, 3, 4])))
);


ALTER TABLE public.order_h2 OWNER TO bucket_admin;

--
-- TOC entry 262 (class 1259 OID 17017)
-- Name: order_h3; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.order_h3 (
    order_id integer DEFAULT nextval('public.order_order_id_seq'::regclass) NOT NULL,
    buyer_id integer NOT NULL,
    contact_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    voucher_id integer,
    order_date timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    shipping_fee numeric(18,2) DEFAULT 0,
    discount_amount numeric(18,2) DEFAULT 0,
    final_amount numeric(18,2) NOT NULL,
    order_status smallint DEFAULT 0 NOT NULL,
    shipping_address text,
    tracking_number character varying(100),
    notes text,
    is_deleted boolean DEFAULT false NOT NULL,
    operation_id uuid,
    CONSTRAINT order_order_status_check CHECK ((order_status = ANY (ARRAY[0, 1, 2, 3, 4])))
);


ALTER TABLE public.order_h3 OWNER TO bucket_admin;

--
-- TOC entry 295 (class 1259 OID 17572)
-- Name: payment_intent; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.payment_intent (
    order_id integer NOT NULL,
    request_id uuid NOT NULL,
    provider_id text,
    state text DEFAULT 'pending'::text NOT NULL,
    provider_response jsonb,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.payment_intent OWNER TO bucket_admin;

--
-- TOC entry 239 (class 1259 OID 16668)
-- Name: payment_method; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.payment_method (
    payment_method_id integer NOT NULL,
    method_name character varying(50) NOT NULL,
    is_online boolean NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL
);


ALTER TABLE public.payment_method OWNER TO bucket_admin;

--
-- TOC entry 238 (class 1259 OID 16667)
-- Name: payment_method_payment_method_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.payment_method_payment_method_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.payment_method_payment_method_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4398 (class 0 OID 0)
-- Dependencies: 238
-- Name: payment_method_payment_method_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.payment_method_payment_method_id_seq OWNED BY public.payment_method.payment_method_id;


--
-- TOC entry 233 (class 1259 OID 16592)
-- Name: product; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.product (
    product_id integer NOT NULL,
    seller_id integer NOT NULL,
    category_id integer NOT NULL,
    title character varying(255) NOT NULL,
    description text,
    price numeric(18,2) NOT NULL,
    quantity integer NOT NULL,
    view_count integer DEFAULT 0 NOT NULL,
    video_url character varying(500),
    status smallint DEFAULT 0 NOT NULL,
    reject_reason character varying(500),
    approved_by integer,
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone,
    sold_at timestamp without time zone,
    weight_grams integer,
    dimensions character varying(50),
    condition_rating smallint,
    warranty_months integer DEFAULT 0,
    transfer_method smallint DEFAULT 1 NOT NULL,
    CONSTRAINT product_condition_rating_check CHECK (((condition_rating >= 1) AND (condition_rating <= 10))),
    CONSTRAINT product_price_check CHECK ((price >= (0)::numeric)),
    CONSTRAINT product_quantity_check CHECK ((quantity >= 0)),
    CONSTRAINT product_status_check CHECK ((status = ANY (ARRAY[0, 1, 2, 3]))),
    CONSTRAINT product_transfer_method_check CHECK ((transfer_method = ANY (ARRAY[1, 2])))
);


ALTER TABLE public.product OWNER TO bucket_admin;

--
-- TOC entry 235 (class 1259 OID 16633)
-- Name: product_image; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.product_image (
    image_id integer NOT NULL,
    product_id integer NOT NULL,
    image_url character varying(500) NOT NULL,
    alt_text character varying(255),
    is_primary boolean DEFAULT false NOT NULL,
    display_order integer DEFAULT 0 NOT NULL,
    uploaded_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    content_type character varying(100),
    size_bytes bigint,
    CONSTRAINT product_image_size_bytes_check CHECK ((size_bytes >= 0))
);


ALTER TABLE public.product_image OWNER TO bucket_admin;

--
-- TOC entry 234 (class 1259 OID 16632)
-- Name: product_image_image_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.product_image_image_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_image_image_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4402 (class 0 OID 0)
-- Dependencies: 234
-- Name: product_image_image_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.product_image_image_id_seq OWNED BY public.product_image.image_id;


--
-- TOC entry 232 (class 1259 OID 16591)
-- Name: product_product_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.product_product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.product_product_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4404 (class 0 OID 0)
-- Dependencies: 232
-- Name: product_product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.product_product_id_seq OWNED BY public.product.product_id;


--
-- TOC entry 278 (class 1259 OID 17322)
-- Name: report_daily_sales; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.report_daily_sales (
    report_date date NOT NULL,
    seller_id integer NOT NULL,
    category_id integer NOT NULL,
    orders_count bigint NOT NULL,
    item_quantity bigint NOT NULL,
    gross_sales_vnd numeric(30,0) NOT NULL,
    refreshed_at timestamp with time zone NOT NULL,
    run_id uuid NOT NULL
);


ALTER TABLE public.report_daily_sales OWNER TO bucket_admin;

--
-- TOC entry 252 (class 1259 OID 16827)
-- Name: review; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.review (
    review_id integer NOT NULL,
    product_id integer NOT NULL,
    buyer_id integer NOT NULL,
    rating smallint NOT NULL,
    title character varying(255),
    content text,
    is_verified_purchase boolean DEFAULT false NOT NULL,
    helpful_count integer DEFAULT 0 NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone,
    is_deleted boolean DEFAULT false NOT NULL,
    CONSTRAINT review_rating_check CHECK (((rating >= 0) AND (rating <= 5)))
);


ALTER TABLE public.review OWNER TO bucket_admin;

--
-- TOC entry 251 (class 1259 OID 16826)
-- Name: review_review_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.review_review_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.review_review_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4408 (class 0 OID 0)
-- Dependencies: 251
-- Name: review_review_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.review_review_id_seq OWNED BY public.review.review_id;


--
-- TOC entry 226 (class 1259 OID 16515)
-- Name: role; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.role (
    role_id integer NOT NULL,
    role_name character varying(50) NOT NULL,
    description character varying(255),
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone
);


ALTER TABLE public.role OWNER TO bucket_admin;

--
-- TOC entry 225 (class 1259 OID 16514)
-- Name: role_role_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.role_role_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.role_role_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4411 (class 0 OID 0)
-- Dependencies: 225
-- Name: role_role_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.role_role_id_seq OWNED BY public.role.role_id;


--
-- TOC entry 291 (class 1259 OID 17507)
-- Name: seed_entities; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.seed_entities (
    dataset_id text NOT NULL,
    entity text NOT NULL,
    logical_key text NOT NULL,
    global_id integer NOT NULL,
    content_hash text NOT NULL
);


ALTER TABLE public.seed_entities OWNER TO bucket_admin;

--
-- TOC entry 299 (class 1259 OID 17660)
-- Name: seed_manifest; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.seed_manifest (
    run_id uuid NOT NULL,
    manifest jsonb NOT NULL,
    verification jsonb NOT NULL,
    verified_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.seed_manifest OWNER TO bucket_admin;

--
-- TOC entry 290 (class 1259 OID 17496)
-- Name: seed_runs; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.seed_runs (
    run_id uuid NOT NULL,
    dataset_id text NOT NULL,
    dataset_hash text NOT NULL,
    plan jsonb NOT NULL,
    state text DEFAULT 'pending'::text NOT NULL,
    phase text,
    error_code text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.seed_runs OWNER TO bucket_admin;

--
-- TOC entry 287 (class 1259 OID 17450)
-- Name: seller_bucket; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.seller_bucket (
    seller_id integer NOT NULL,
    bucket_id integer NOT NULL
);


ALTER TABLE public.seller_bucket OWNER TO bucket_admin;

--
-- TOC entry 248 (class 1259 OID 16791)
-- Name: shopping_cart; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.shopping_cart (
    cart_id integer NOT NULL,
    user_id integer NOT NULL,
    last_updated timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.shopping_cart OWNER TO bucket_admin;

--
-- TOC entry 247 (class 1259 OID 16790)
-- Name: shopping_cart_cart_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.shopping_cart_cart_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.shopping_cart_cart_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4418 (class 0 OID 0)
-- Dependencies: 247
-- Name: shopping_cart_cart_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.shopping_cart_cart_id_seq OWNED BY public.shopping_cart.cart_id;


--
-- TOC entry 250 (class 1259 OID 16806)
-- Name: shopping_cart_item; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.shopping_cart_item (
    cart_item_id integer NOT NULL,
    cart_id integer NOT NULL,
    product_id integer NOT NULL,
    quantity integer NOT NULL,
    added_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    reservation_id uuid,
    CONSTRAINT shopping_cart_item_quantity_check CHECK ((quantity > 0))
);


ALTER TABLE public.shopping_cart_item OWNER TO bucket_admin;

--
-- TOC entry 249 (class 1259 OID 16805)
-- Name: shopping_cart_item_cart_item_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.shopping_cart_item_cart_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.shopping_cart_item_cart_item_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4421 (class 0 OID 0)
-- Dependencies: 249
-- Name: shopping_cart_item_cart_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.shopping_cart_item_cart_item_id_seq OWNED BY public.shopping_cart_item.cart_item_id;


--
-- TOC entry 285 (class 1259 OID 17423)
-- Name: site_registry; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.site_registry (
    site_id text NOT NULL,
    dsn_alias text NOT NULL,
    active boolean DEFAULT true NOT NULL
);


ALTER TABLE public.site_registry OWNER TO bucket_admin;

--
-- TOC entry 255 (class 1259 OID 16872)
-- Name: system_feedback; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_feedback (
    feedback_id integer NOT NULL,
    user_id integer,
    guest_email character varying(255),
    subject character varying(200) NOT NULL,
    content text NOT NULL,
    status smallint DEFAULT 0,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_feedback OWNER TO bucket_admin;

--
-- TOC entry 254 (class 1259 OID 16871)
-- Name: system_feedback_feedback_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.system_feedback_feedback_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.system_feedback_feedback_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4425 (class 0 OID 0)
-- Dependencies: 254
-- Name: system_feedback_feedback_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.system_feedback_feedback_id_seq OWNED BY public.system_feedback.feedback_id;


--
-- TOC entry 263 (class 1259 OID 17137)
-- Name: system_log; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log (
    log_id bigint NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
)
PARTITION BY RANGE (created_at);


ALTER TABLE public.system_log OWNER TO bucket_admin;

--
-- TOC entry 253 (class 1259 OID 16853)
-- Name: system_log_log_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.system_log_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.system_log_log_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4428 (class 0 OID 0)
-- Dependencies: 253
-- Name: system_log_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.system_log_log_id_seq OWNED BY public.system_log.log_id;


--
-- TOC entry 264 (class 1259 OID 17144)
-- Name: system_log_202611; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log_202611 (
    log_id bigint DEFAULT nextval('public.system_log_log_id_seq'::regclass) NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_log_202611 OWNER TO bucket_admin;

--
-- TOC entry 265 (class 1259 OID 17153)
-- Name: system_log_202612; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log_202612 (
    log_id bigint DEFAULT nextval('public.system_log_log_id_seq'::regclass) NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_log_202612 OWNER TO bucket_admin;

--
-- TOC entry 266 (class 1259 OID 17162)
-- Name: system_log_202701; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log_202701 (
    log_id bigint DEFAULT nextval('public.system_log_log_id_seq'::regclass) NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_log_202701 OWNER TO bucket_admin;

--
-- TOC entry 267 (class 1259 OID 17171)
-- Name: system_log_202702; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log_202702 (
    log_id bigint DEFAULT nextval('public.system_log_log_id_seq'::regclass) NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_log_202702 OWNER TO bucket_admin;

--
-- TOC entry 268 (class 1259 OID 17180)
-- Name: system_log_default; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.system_log_default (
    log_id bigint DEFAULT nextval('public.system_log_log_id_seq'::regclass) NOT NULL,
    user_id integer,
    action character varying(100) NOT NULL,
    resource_type character varying(50),
    resource_id integer,
    details text,
    ip_address character varying(45),
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.system_log_default OWNER TO bucket_admin;

--
-- TOC entry 246 (class 1259 OID 16754)
-- Name: transaction; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.transaction (
    transaction_id integer NOT NULL,
    order_id integer NOT NULL,
    user_id integer NOT NULL,
    payment_method_id integer NOT NULL,
    amount numeric(18,4) NOT NULL,
    balance_before numeric(18,4) DEFAULT 0.0000,
    balance_after numeric(18,4) DEFAULT 0.0000,
    transaction_status smallint DEFAULT 0 NOT NULL,
    fraud_score numeric(5,2) DEFAULT 0.00,
    reference_number character varying(100),
    provider_transaction_id character varying(100),
    address text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT transaction_amount_check CHECK ((amount >= (0)::numeric))
);


ALTER TABLE public.transaction OWNER TO bucket_admin;

--
-- TOC entry 245 (class 1259 OID 16753)
-- Name: transaction_transaction_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.transaction_transaction_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.transaction_transaction_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4436 (class 0 OID 0)
-- Dependencies: 245
-- Name: transaction_transaction_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.transaction_transaction_id_seq OWNED BY public.transaction.transaction_id;


--
-- TOC entry 228 (class 1259 OID 16528)
-- Name: user_core; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.user_core (
    user_id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone,
    last_login timestamp without time zone,
    email_verified boolean DEFAULT false NOT NULL,
    trust_score numeric(5,2) DEFAULT 0.0
);


ALTER TABLE public.user_core OWNER TO bucket_admin;

--
-- TOC entry 269 (class 1259 OID 17232)
-- Name: user_profile; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.user_profile (
    user_id integer NOT NULL,
    full_name character varying(100) NOT NULL,
    phone_number character varying(15),
    address character varying(255),
    avatar_url character varying(500)
);


ALTER TABLE public.user_profile OWNER TO bucket_admin;

--
-- TOC entry 229 (class 1259 OID 16553)
-- Name: user_role; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.user_role (
    user_id integer NOT NULL,
    role_id integer NOT NULL
);


ALTER TABLE public.user_role OWNER TO bucket_admin;

--
-- TOC entry 270 (class 1259 OID 17244)
-- Name: user_secret; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.user_secret (
    user_id integer NOT NULL,
    password_hash character varying(255) NOT NULL,
    random_key character varying(64) NOT NULL,
    email_verification_token character varying(255),
    password_reset_token character varying(255),
    password_reset_expires timestamp without time zone
);


ALTER TABLE public.user_secret OWNER TO bucket_admin;

--
-- TOC entry 227 (class 1259 OID 16527)
-- Name: user_user_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.user_user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_user_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4442 (class 0 OID 0)
-- Dependencies: 227
-- Name: user_user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.user_user_id_seq OWNED BY public.user_core.user_id;


--
-- TOC entry 271 (class 1259 OID 17258)
-- Name: user_wallet; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.user_wallet (
    user_id integer NOT NULL,
    balance numeric(18,4) DEFAULT 10000000.00 NOT NULL
);


ALTER TABLE public.user_wallet OWNER TO bucket_admin;

--
-- TOC entry 257 (class 1259 OID 16891)
-- Name: violation_log; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.violation_log (
    log_id integer NOT NULL,
    user_id integer NOT NULL,
    reason character varying(500) NOT NULL,
    action_taken character varying(50) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.violation_log OWNER TO bucket_admin;

--
-- TOC entry 256 (class 1259 OID 16890)
-- Name: violation_log_log_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.violation_log_log_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.violation_log_log_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4446 (class 0 OID 0)
-- Dependencies: 256
-- Name: violation_log_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.violation_log_log_id_seq OWNED BY public.violation_log.log_id;


--
-- TOC entry 237 (class 1259 OID 16651)
-- Name: voucher; Type: TABLE; Schema: public; Owner: bucket_admin
--

CREATE TABLE public.voucher (
    voucher_id integer NOT NULL,
    code character varying(50) NOT NULL,
    description character varying(255),
    discount_type smallint DEFAULT 0 NOT NULL,
    discount_value numeric(18,2) NOT NULL,
    max_usage integer,
    usage_count integer DEFAULT 0 NOT NULL,
    min_order_amount numeric(18,2),
    valid_from timestamp without time zone NOT NULL,
    valid_to timestamp without time zone NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    is_deleted boolean DEFAULT false NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.voucher OWNER TO bucket_admin;

--
-- TOC entry 236 (class 1259 OID 16650)
-- Name: voucher_voucher_id_seq; Type: SEQUENCE; Schema: public; Owner: bucket_admin
--

CREATE SEQUENCE public.voucher_voucher_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.voucher_voucher_id_seq OWNER TO bucket_admin;

--
-- TOC entry 4449 (class 0 OID 0)
-- Dependencies: 236
-- Name: voucher_voucher_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: bucket_admin
--

ALTER SEQUENCE public.voucher_voucher_id_seq OWNED BY public.voucher.voucher_id;


--
-- TOC entry 3661 (class 0 OID 0)
-- Name: order_h0; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order" ATTACH PARTITION public.order_h0 FOR VALUES WITH (modulus 4, remainder 0);


--
-- TOC entry 3662 (class 0 OID 0)
-- Name: order_h1; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order" ATTACH PARTITION public.order_h1 FOR VALUES WITH (modulus 4, remainder 1);


--
-- TOC entry 3663 (class 0 OID 0)
-- Name: order_h2; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order" ATTACH PARTITION public.order_h2 FOR VALUES WITH (modulus 4, remainder 2);


--
-- TOC entry 3664 (class 0 OID 0)
-- Name: order_h3; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order" ATTACH PARTITION public.order_h3 FOR VALUES WITH (modulus 4, remainder 3);


--
-- TOC entry 3665 (class 0 OID 0)
-- Name: system_log_202611; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ATTACH PARTITION public.system_log_202611 FOR VALUES FROM ('2026-11-01 00:00:00') TO ('2026-12-01 00:00:00');


--
-- TOC entry 3666 (class 0 OID 0)
-- Name: system_log_202612; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ATTACH PARTITION public.system_log_202612 FOR VALUES FROM ('2026-12-01 00:00:00') TO ('2027-01-01 00:00:00');


--
-- TOC entry 3667 (class 0 OID 0)
-- Name: system_log_202701; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ATTACH PARTITION public.system_log_202701 FOR VALUES FROM ('2027-01-01 00:00:00') TO ('2027-02-01 00:00:00');


--
-- TOC entry 3668 (class 0 OID 0)
-- Name: system_log_202702; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ATTACH PARTITION public.system_log_202702 FOR VALUES FROM ('2027-02-01 00:00:00') TO ('2027-03-01 00:00:00');


--
-- TOC entry 3669 (class 0 OID 0)
-- Name: system_log_default; Type: TABLE ATTACH; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ATTACH PARTITION public.system_log_default DEFAULT;


--
-- TOC entry 3792 (class 2604 OID 17398)
-- Name: app_event event_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.app_event ALTER COLUMN event_id SET DEFAULT nextval('public.app_event_event_id_seq'::regclass);


--
-- TOC entry 3679 (class 2604 OID 16572)
-- Name: category category_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.category ALTER COLUMN category_id SET DEFAULT nextval('public.category_category_id_seq'::regclass);


--
-- TOC entry 3702 (class 2604 OID 16681)
-- Name: contact_info contact_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.contact_info ALTER COLUMN contact_id SET DEFAULT nextval('public.contact_info_contact_id_seq'::regclass);


--
-- TOC entry 3772 (class 2604 OID 17287)
-- Name: etl_outbox event_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.etl_outbox ALTER COLUMN event_id SET DEFAULT nextval('public.etl_outbox_event_id_seq'::regclass);


--
-- TOC entry 3784 (class 2604 OID 17351)
-- Name: media_deletions deletion_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.media_deletions ALTER COLUMN deletion_id SET DEFAULT nextval('public.media_deletions_deletion_id_seq'::regclass);


--
-- TOC entry 3728 (class 2604 OID 16950)
-- Name: order order_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order" ALTER COLUMN order_id SET DEFAULT nextval('public.order_order_id_seq'::regclass);


--
-- TOC entry 3706 (class 2604 OID 16738)
-- Name: order_detail order_detail_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_detail ALTER COLUMN order_detail_id SET DEFAULT nextval('public.order_detail_order_detail_id_seq'::regclass);


--
-- TOC entry 3700 (class 2604 OID 16671)
-- Name: payment_method payment_method_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_method ALTER COLUMN payment_method_id SET DEFAULT nextval('public.payment_method_payment_method_id_seq'::regclass);


--
-- TOC entry 3683 (class 2604 OID 16595)
-- Name: product product_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product ALTER COLUMN product_id SET DEFAULT nextval('public.product_product_id_seq'::regclass);


--
-- TOC entry 3690 (class 2604 OID 16636)
-- Name: product_image image_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product_image ALTER COLUMN image_id SET DEFAULT nextval('public.product_image_image_id_seq'::regclass);


--
-- TOC entry 3718 (class 2604 OID 16830)
-- Name: review review_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.review ALTER COLUMN review_id SET DEFAULT nextval('public.review_review_id_seq'::regclass);


--
-- TOC entry 3670 (class 2604 OID 16518)
-- Name: role role_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.role ALTER COLUMN role_id SET DEFAULT nextval('public.role_role_id_seq'::regclass);


--
-- TOC entry 3714 (class 2604 OID 16794)
-- Name: shopping_cart cart_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart ALTER COLUMN cart_id SET DEFAULT nextval('public.shopping_cart_cart_id_seq'::regclass);


--
-- TOC entry 3716 (class 2604 OID 16809)
-- Name: shopping_cart_item cart_item_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart_item ALTER COLUMN cart_item_id SET DEFAULT nextval('public.shopping_cart_item_cart_item_id_seq'::regclass);


--
-- TOC entry 3723 (class 2604 OID 16875)
-- Name: system_feedback feedback_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_feedback ALTER COLUMN feedback_id SET DEFAULT nextval('public.system_feedback_feedback_id_seq'::regclass);


--
-- TOC entry 3758 (class 2604 OID 17140)
-- Name: system_log log_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log ALTER COLUMN log_id SET DEFAULT nextval('public.system_log_log_id_seq'::regclass);


--
-- TOC entry 3707 (class 2604 OID 16757)
-- Name: transaction transaction_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction ALTER COLUMN transaction_id SET DEFAULT nextval('public.transaction_transaction_id_seq'::regclass);


--
-- TOC entry 3673 (class 2604 OID 16531)
-- Name: user_core user_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_core ALTER COLUMN user_id SET DEFAULT nextval('public.user_user_id_seq'::regclass);


--
-- TOC entry 3726 (class 2604 OID 16894)
-- Name: violation_log log_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.violation_log ALTER COLUMN log_id SET DEFAULT nextval('public.violation_log_log_id_seq'::regclass);


--
-- TOC entry 3694 (class 2604 OID 16654)
-- Name: voucher voucher_id; Type: DEFAULT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.voucher ALTER COLUMN voucher_id SET DEFAULT nextval('public.voucher_voucher_id_seq'::regclass);


--
-- TOC entry 4049 (class 2606 OID 17415)
-- Name: app_delivery app_delivery_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.app_delivery
    ADD CONSTRAINT app_delivery_pkey PRIMARY KEY (event_id, target);


--
-- TOC entry 4046 (class 2606 OID 17403)
-- Name: app_event app_event_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.app_event
    ADD CONSTRAINT app_event_pkey PRIMARY KEY (event_id);


--
-- TOC entry 4055 (class 2606 OID 17444)
-- Name: bucket_assignment bucket_assignment_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_assignment
    ADD CONSTRAINT bucket_assignment_pkey PRIMARY KEY (bucket_id);


--
-- TOC entry 4081 (class 2606 OID 17571)
-- Name: bucket_extension bucket_extension_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_extension
    ADD CONSTRAINT bucket_extension_pkey PRIMARY KEY (name);


--
-- TOC entry 4099 (class 2606 OID 44724)
-- Name: bucket_index_release bucket_index_release_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_index_release
    ADD CONSTRAINT bucket_index_release_pkey PRIMARY KEY (revision);


--
-- TOC entry 4043 (class 2606 OID 17393)
-- Name: bucket_installation bucket_installation_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_installation
    ADD CONSTRAINT bucket_installation_pkey PRIMARY KEY (singleton);


--
-- TOC entry 4077 (class 2606 OID 17524)
-- Name: bucket_moves bucket_moves_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_moves
    ADD CONSTRAINT bucket_moves_pkey PRIMARY KEY (operation_id);


--
-- TOC entry 4097 (class 2606 OID 17681)
-- Name: bucket_worker_state bucket_worker_state_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_worker_state
    ADD CONSTRAINT bucket_worker_state_pkey PRIMARY KEY (name);


--
-- TOC entry 3928 (class 2606 OID 17555)
-- Name: shopping_cart_item cart_unique_product; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart_item
    ADD CONSTRAINT cart_unique_product UNIQUE (cart_id, product_id);


--
-- TOC entry 4059 (class 2606 OID 17475)
-- Name: catalogue_directory catalogue_directory_operation_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.catalogue_directory
    ADD CONSTRAINT catalogue_directory_operation_id_key UNIQUE (operation_id);


--
-- TOC entry 4061 (class 2606 OID 17473)
-- Name: catalogue_directory catalogue_directory_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.catalogue_directory
    ADD CONSTRAINT catalogue_directory_pkey PRIMARY KEY (product_id);


--
-- TOC entry 4063 (class 2606 OID 17477)
-- Name: catalogue_directory catalogue_directory_product_id_seller_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.catalogue_directory
    ADD CONSTRAINT catalogue_directory_product_id_seller_id_key UNIQUE (product_id, seller_id);


--
-- TOC entry 3872 (class 2606 OID 16581)
-- Name: category category_name_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.category
    ADD CONSTRAINT category_name_key UNIQUE (name);


--
-- TOC entry 3874 (class 2606 OID 16579)
-- Name: category category_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.category
    ADD CONSTRAINT category_pkey PRIMARY KEY (category_id);


--
-- TOC entry 4079 (class 2606 OID 17533)
-- Name: commerce_operation commerce_operation_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.commerce_operation
    ADD CONSTRAINT commerce_operation_pkey PRIMARY KEY (operation_id);


--
-- TOC entry 3908 (class 2606 OID 16688)
-- Name: contact_info contact_info_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.contact_info
    ADD CONSTRAINT contact_info_pkey PRIMARY KEY (contact_id);


--
-- TOC entry 4025 (class 2606 OID 17299)
-- Name: etl_outbox etl_outbox_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.etl_outbox
    ADD CONSTRAINT etl_outbox_pkey PRIMARY KEY (event_id);


--
-- TOC entry 4030 (class 2606 OID 17313)
-- Name: etl_runs etl_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.etl_runs
    ADD CONSTRAINT etl_runs_pkey PRIMARY KEY (run_id);


--
-- TOC entry 4034 (class 2606 OID 17321)
-- Name: etl_state etl_state_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.etl_state
    ADD CONSTRAINT etl_state_pkey PRIMARY KEY (name);


--
-- TOC entry 4023 (class 2606 OID 17282)
-- Name: etl_time_origin etl_time_origin_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.etl_time_origin
    ADD CONSTRAINT etl_time_origin_pkey PRIMARY KEY (source_table, source_key, field_name);


--
-- TOC entry 4066 (class 2606 OID 17495)
-- Name: global_id_allocator global_id_allocator_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.global_id_allocator
    ADD CONSTRAINT global_id_allocator_pkey PRIMARY KEY (entity);


--
-- TOC entry 4093 (class 2606 OID 17659)
-- Name: graph_projection_state graph_projection_state_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.graph_projection_state
    ADD CONSTRAINT graph_projection_state_pkey PRIMARY KEY (singleton);


--
-- TOC entry 4039 (class 2606 OID 17361)
-- Name: media_deletions media_deletions_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.media_deletions
    ADD CONSTRAINT media_deletions_pkey PRIMARY KEY (deletion_id);


--
-- TOC entry 4041 (class 2606 OID 17363)
-- Name: media_deletions media_deletions_url_path_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.media_deletions
    ADD CONSTRAINT media_deletions_url_path_key UNIQUE (url_path);


--
-- TOC entry 4091 (class 2606 OID 17646)
-- Name: migration_import migration_import_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.migration_import
    ADD CONSTRAINT migration_import_pkey PRIMARY KEY (source_hash);


--
-- TOC entry 3954 (class 2606 OID 16958)
-- Name: order order_day4_new_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public."order"
    ADD CONSTRAINT order_day4_new_pkey PRIMARY KEY (order_id);


--
-- TOC entry 3914 (class 2606 OID 16741)
-- Name: order_detail order_detail_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_detail
    ADD CONSTRAINT order_detail_pkey PRIMARY KEY (order_detail_id);


--
-- TOC entry 4089 (class 2606 OID 17608)
-- Name: order_fulfillment order_fulfillment_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_fulfillment
    ADD CONSTRAINT order_fulfillment_pkey PRIMARY KEY (order_id, seller_id);


--
-- TOC entry 3960 (class 2606 OID 16974)
-- Name: order_h0 order_h0_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_h0
    ADD CONSTRAINT order_h0_pkey PRIMARY KEY (order_id);


--
-- TOC entry 3967 (class 2606 OID 16992)
-- Name: order_h1 order_h1_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_h1
    ADD CONSTRAINT order_h1_pkey PRIMARY KEY (order_id);


--
-- TOC entry 3974 (class 2606 OID 17010)
-- Name: order_h2 order_h2_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_h2
    ADD CONSTRAINT order_h2_pkey PRIMARY KEY (order_id);


--
-- TOC entry 3981 (class 2606 OID 17028)
-- Name: order_h3 order_h3_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_h3
    ADD CONSTRAINT order_h3_pkey PRIMARY KEY (order_id);


--
-- TOC entry 4083 (class 2606 OID 17580)
-- Name: payment_intent payment_intent_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_intent
    ADD CONSTRAINT payment_intent_pkey PRIMARY KEY (order_id);


--
-- TOC entry 4085 (class 2606 OID 17584)
-- Name: payment_intent payment_intent_provider_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_intent
    ADD CONSTRAINT payment_intent_provider_id_key UNIQUE (provider_id);


--
-- TOC entry 4087 (class 2606 OID 17582)
-- Name: payment_intent payment_intent_request_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_intent
    ADD CONSTRAINT payment_intent_request_id_key UNIQUE (request_id);


--
-- TOC entry 3904 (class 2606 OID 16676)
-- Name: payment_method payment_method_method_name_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_method
    ADD CONSTRAINT payment_method_method_name_key UNIQUE (method_name);


--
-- TOC entry 3906 (class 2606 OID 16674)
-- Name: payment_method payment_method_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_method
    ADD CONSTRAINT payment_method_pkey PRIMARY KEY (payment_method_id);


--
-- TOC entry 3895 (class 2606 OID 16643)
-- Name: product_image product_image_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product_image
    ADD CONSTRAINT product_image_pkey PRIMARY KEY (image_id);


--
-- TOC entry 3891 (class 2606 OID 16610)
-- Name: product product_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_pkey PRIMARY KEY (product_id);


--
-- TOC entry 4036 (class 2606 OID 17326)
-- Name: report_daily_sales report_daily_sales_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.report_daily_sales
    ADD CONSTRAINT report_daily_sales_pkey PRIMARY KEY (report_date, seller_id, category_id);


--
-- TOC entry 3938 (class 2606 OID 16839)
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (review_id);


--
-- TOC entry 3854 (class 2606 OID 16522)
-- Name: role role_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.role
    ADD CONSTRAINT role_pkey PRIMARY KEY (role_id);


--
-- TOC entry 3856 (class 2606 OID 16524)
-- Name: role role_role_name_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.role
    ADD CONSTRAINT role_role_name_key UNIQUE (role_name);


--
-- TOC entry 4072 (class 2606 OID 17515)
-- Name: seed_entities seed_entities_entity_global_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_entities
    ADD CONSTRAINT seed_entities_entity_global_id_key UNIQUE (entity, global_id);


--
-- TOC entry 4074 (class 2606 OID 17513)
-- Name: seed_entities seed_entities_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_entities
    ADD CONSTRAINT seed_entities_pkey PRIMARY KEY (dataset_id, entity, logical_key);


--
-- TOC entry 4095 (class 2606 OID 17667)
-- Name: seed_manifest seed_manifest_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_manifest
    ADD CONSTRAINT seed_manifest_pkey PRIMARY KEY (run_id);


--
-- TOC entry 4068 (class 2606 OID 17506)
-- Name: seed_runs seed_runs_dataset_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_runs
    ADD CONSTRAINT seed_runs_dataset_id_key UNIQUE (dataset_id);


--
-- TOC entry 4070 (class 2606 OID 17504)
-- Name: seed_runs seed_runs_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_runs
    ADD CONSTRAINT seed_runs_pkey PRIMARY KEY (run_id);


--
-- TOC entry 4057 (class 2606 OID 17454)
-- Name: seller_bucket seller_bucket_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seller_bucket
    ADD CONSTRAINT seller_bucket_pkey PRIMARY KEY (seller_id);


--
-- TOC entry 3932 (class 2606 OID 16813)
-- Name: shopping_cart_item shopping_cart_item_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart_item
    ADD CONSTRAINT shopping_cart_item_pkey PRIMARY KEY (cart_item_id);


--
-- TOC entry 3924 (class 2606 OID 16797)
-- Name: shopping_cart shopping_cart_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart
    ADD CONSTRAINT shopping_cart_pkey PRIMARY KEY (cart_id);


--
-- TOC entry 3926 (class 2606 OID 16799)
-- Name: shopping_cart shopping_cart_user_id_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart
    ADD CONSTRAINT shopping_cart_user_id_key UNIQUE (user_id);


--
-- TOC entry 4051 (class 2606 OID 17432)
-- Name: site_registry site_registry_dsn_alias_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.site_registry
    ADD CONSTRAINT site_registry_dsn_alias_key UNIQUE (dsn_alias);


--
-- TOC entry 4053 (class 2606 OID 17430)
-- Name: site_registry site_registry_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.site_registry
    ADD CONSTRAINT site_registry_pkey PRIMARY KEY (site_id);


--
-- TOC entry 3943 (class 2606 OID 16881)
-- Name: system_feedback system_feedback_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_feedback
    ADD CONSTRAINT system_feedback_pkey PRIMARY KEY (feedback_id);


--
-- TOC entry 3987 (class 2606 OID 17143)
-- Name: system_log system_log_day4_new_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log
    ADD CONSTRAINT system_log_day4_new_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 3991 (class 2606 OID 17150)
-- Name: system_log_202611 system_log_202611_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log_202611
    ADD CONSTRAINT system_log_202611_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 3996 (class 2606 OID 17159)
-- Name: system_log_202612 system_log_202612_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log_202612
    ADD CONSTRAINT system_log_202612_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 4001 (class 2606 OID 17168)
-- Name: system_log_202701 system_log_202701_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log_202701
    ADD CONSTRAINT system_log_202701_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 4006 (class 2606 OID 17177)
-- Name: system_log_202702 system_log_202702_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log_202702
    ADD CONSTRAINT system_log_202702_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 4011 (class 2606 OID 17186)
-- Name: system_log_default system_log_default_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_log_default
    ADD CONSTRAINT system_log_default_pkey PRIMARY KEY (log_id, created_at);


--
-- TOC entry 3920 (class 2606 OID 16768)
-- Name: transaction transaction_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_pkey PRIMARY KEY (transaction_id);


--
-- TOC entry 3922 (class 2606 OID 16770)
-- Name: transaction transaction_reference_number_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_reference_number_key UNIQUE (reference_number);


--
-- TOC entry 3863 (class 2606 OID 16545)
-- Name: user_core user_email_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_core
    ADD CONSTRAINT user_email_key UNIQUE (email);


--
-- TOC entry 3865 (class 2606 OID 16541)
-- Name: user_core user_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_core
    ADD CONSTRAINT user_pkey PRIMARY KEY (user_id);


--
-- TOC entry 4015 (class 2606 OID 17238)
-- Name: user_profile user_profile_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_profile
    ADD CONSTRAINT user_profile_pkey PRIMARY KEY (user_id);


--
-- TOC entry 3870 (class 2606 OID 16557)
-- Name: user_role user_role_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_role
    ADD CONSTRAINT user_role_pkey PRIMARY KEY (user_id, role_id);


--
-- TOC entry 4017 (class 2606 OID 17250)
-- Name: user_secret user_secret_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_secret
    ADD CONSTRAINT user_secret_pkey PRIMARY KEY (user_id);


--
-- TOC entry 4019 (class 2606 OID 17252)
-- Name: user_secret user_secret_random_key_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_secret
    ADD CONSTRAINT user_secret_random_key_key UNIQUE (random_key);


--
-- TOC entry 3867 (class 2606 OID 16543)
-- Name: user_core user_username_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_core
    ADD CONSTRAINT user_username_key UNIQUE (username);


--
-- TOC entry 4021 (class 2606 OID 17263)
-- Name: user_wallet user_wallet_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_wallet
    ADD CONSTRAINT user_wallet_pkey PRIMARY KEY (user_id);


--
-- TOC entry 3947 (class 2606 OID 16899)
-- Name: violation_log violation_log_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.violation_log
    ADD CONSTRAINT violation_log_pkey PRIMARY KEY (log_id);


--
-- TOC entry 3900 (class 2606 OID 16663)
-- Name: voucher voucher_code_key; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.voucher
    ADD CONSTRAINT voucher_code_key UNIQUE (code);


--
-- TOC entry 3902 (class 2606 OID 16661)
-- Name: voucher voucher_pkey; Type: CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.voucher
    ADD CONSTRAINT voucher_pkey PRIMARY KEY (voucher_id);


--
-- TOC entry 4047 (class 1259 OID 17421)
-- Name: app_delivery_pending; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX app_delivery_pending ON public.app_delivery USING btree (target, available_at, event_id) WHERE (status = 'pending'::text);


--
-- TOC entry 4044 (class 1259 OID 17685)
-- Name: app_event_entity_boundary; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX app_event_entity_boundary ON public.app_event USING btree (entity, entity_id, event_id);


--
-- TOC entry 4075 (class 1259 OID 17525)
-- Name: bucket_moves_open; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX bucket_moves_open ON public.bucket_moves USING btree (bucket_id) WHERE (state <> ALL (ARRAY['complete'::text, 'cancelled'::text]));


--
-- TOC entry 4064 (class 1259 OID 17684)
-- Name: catalogue_directory_seller; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX catalogue_directory_seller ON public.catalogue_directory USING btree (seller_id, product_id);


--
-- TOC entry 3875 (class 1259 OID 16590)
-- Name: idx_category_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_category_created_at ON public.category USING btree (created_at);


--
-- TOC entry 3876 (class 1259 OID 16589)
-- Name: idx_category_is_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_category_is_active ON public.category USING btree (is_active) WHERE (is_deleted = false);


--
-- TOC entry 3877 (class 1259 OID 16587)
-- Name: idx_category_name_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX idx_category_name_active ON public.category USING btree (name) WHERE (is_deleted = false);


--
-- TOC entry 3878 (class 1259 OID 16588)
-- Name: idx_category_parent; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_category_parent ON public.category USING btree (parent_id) WHERE (is_deleted = false);


--
-- TOC entry 3909 (class 1259 OID 16695)
-- Name: idx_contact_info_default; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_contact_info_default ON public.contact_info USING btree (is_default) WHERE (is_deleted = false);


--
-- TOC entry 3910 (class 1259 OID 16694)
-- Name: idx_contact_info_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_contact_info_user ON public.contact_info USING btree (user_id);


--
-- TOC entry 4026 (class 1259 OID 17378)
-- Name: idx_etl_outbox_entity_pending; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_etl_outbox_entity_pending ON public.etl_outbox USING btree (entity_type, entity_key, event_id) WHERE (status <> 'done'::text);


--
-- TOC entry 4027 (class 1259 OID 17300)
-- Name: idx_etl_outbox_pending; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_etl_outbox_pending ON public.etl_outbox USING btree (available_at, event_id) WHERE (status = ANY (ARRAY['pending'::text, 'dead'::text]));


--
-- TOC entry 4028 (class 1259 OID 17379)
-- Name: idx_etl_outbox_pending_event; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_etl_outbox_pending_event ON public.etl_outbox USING btree (event_id, available_at) WHERE (status = ANY (ARRAY['pending'::text, 'dead'::text]));


--
-- TOC entry 4031 (class 1259 OID 17377)
-- Name: idx_etl_runs_aggregate_success; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_etl_runs_aggregate_success ON public.etl_runs USING btree (ended_at DESC) WHERE ((status = 'success'::text) AND (details ? 'aggregate'::text));


--
-- TOC entry 4032 (class 1259 OID 17376)
-- Name: idx_etl_runs_started; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_etl_runs_started ON public.etl_runs USING btree (started_at DESC);


--
-- TOC entry 4037 (class 1259 OID 17364)
-- Name: idx_media_deletions_due; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_media_deletions_due ON public.media_deletions USING btree (available_at, deletion_id) WHERE (status = 'pending'::text);


--
-- TOC entry 3911 (class 1259 OID 16752)
-- Name: idx_order_detail_order; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_order_detail_order ON public.order_detail USING btree (order_id);


--
-- TOC entry 3912 (class 1259 OID 16938)
-- Name: idx_order_detail_product_order; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_order_detail_product_order ON public.order_detail USING btree (product_id, order_id);


--
-- TOC entry 3948 (class 1259 OID 17371)
-- Name: idx_order_voucher_lookup; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_order_voucher_lookup ON ONLY public."order" USING btree (voucher_id);


--
-- TOC entry 3879 (class 1259 OID 16934)
-- Name: idx_product_catalogue; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_catalogue ON public.product USING btree (category_id, created_at DESC) WHERE ((status = 1) AND (is_deleted = false));


--
-- TOC entry 3880 (class 1259 OID 16627)
-- Name: idx_product_category; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_category ON public.product USING btree (category_id) WHERE (is_deleted = false);


--
-- TOC entry 3881 (class 1259 OID 16630)
-- Name: idx_product_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_created_at ON public.product USING btree (created_at) WHERE (is_deleted = false);


--
-- TOC entry 3882 (class 1259 OID 16936)
-- Name: idx_product_description_trgm; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_description_trgm ON public.product USING gin (description public.gin_trgm_ops) WHERE ((status = 1) AND (is_deleted = false));


--
-- TOC entry 3892 (class 1259 OID 16649)
-- Name: idx_product_image_product; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_image_product ON public.product_image USING btree (product_id);


--
-- TOC entry 3893 (class 1259 OID 17369)
-- Name: idx_product_image_url; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_image_url ON public.product_image USING btree (image_url);


--
-- TOC entry 3883 (class 1259 OID 16629)
-- Name: idx_product_price; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_price ON public.product USING btree (price) WHERE (is_deleted = false);


--
-- TOC entry 3884 (class 1259 OID 16626)
-- Name: idx_product_seller; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_seller ON public.product USING btree (seller_id) WHERE (is_deleted = false);


--
-- TOC entry 3885 (class 1259 OID 16628)
-- Name: idx_product_status; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_status ON public.product USING btree (status) WHERE (is_deleted = false);


--
-- TOC entry 3886 (class 1259 OID 16631)
-- Name: idx_product_title; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_title ON public.product USING gin (to_tsvector('english'::regconfig, (title)::text)) WHERE (is_deleted = false);


--
-- TOC entry 3887 (class 1259 OID 16935)
-- Name: idx_product_title_trgm; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_title_trgm ON public.product USING gin (title public.gin_trgm_ops) WHERE ((status = 1) AND (is_deleted = false));


--
-- TOC entry 3888 (class 1259 OID 17368)
-- Name: idx_product_visible_date_id; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_visible_date_id ON public.product USING btree (created_at DESC, product_id) WHERE ((status = 1) AND (is_deleted = false));


--
-- TOC entry 3889 (class 1259 OID 17381)
-- Name: idx_product_visible_seller_date_id; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_product_visible_seller_date_id ON public.product USING btree (seller_id, created_at DESC, product_id) WHERE ((status = 1) AND (is_deleted = false));


--
-- TOC entry 3934 (class 1259 OID 16851)
-- Name: idx_review_buyer; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_review_buyer ON public.review USING btree (buyer_id);


--
-- TOC entry 3935 (class 1259 OID 16850)
-- Name: idx_review_product; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_review_product ON public.review USING btree (product_id);


--
-- TOC entry 3936 (class 1259 OID 16852)
-- Name: idx_review_rating; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_review_rating ON public.review USING btree (rating);


--
-- TOC entry 3851 (class 1259 OID 16526)
-- Name: idx_role_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_role_created_at ON public.role USING btree (created_at);


--
-- TOC entry 3852 (class 1259 OID 16525)
-- Name: idx_role_name; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_role_name ON public.role USING btree (role_name) WHERE (is_deleted = false);


--
-- TOC entry 3929 (class 1259 OID 16824)
-- Name: idx_shopping_cart_item_cart; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_shopping_cart_item_cart ON public.shopping_cart_item USING btree (cart_id);


--
-- TOC entry 3930 (class 1259 OID 16825)
-- Name: idx_shopping_cart_item_product; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_shopping_cart_item_product ON public.shopping_cart_item USING btree (product_id);


--
-- TOC entry 3939 (class 1259 OID 16889)
-- Name: idx_system_feedback_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_feedback_created_at ON public.system_feedback USING btree (created_at);


--
-- TOC entry 3940 (class 1259 OID 16888)
-- Name: idx_system_feedback_status; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_feedback_status ON public.system_feedback USING btree (status);


--
-- TOC entry 3941 (class 1259 OID 16887)
-- Name: idx_system_feedback_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_feedback_user ON public.system_feedback USING btree (user_id);


--
-- TOC entry 3983 (class 1259 OID 17215)
-- Name: idx_system_log_action; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_log_action ON ONLY public.system_log USING btree (action);


--
-- TOC entry 3984 (class 1259 OID 17221)
-- Name: idx_system_log_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_log_created_at ON ONLY public.system_log USING btree (created_at);


--
-- TOC entry 3985 (class 1259 OID 17209)
-- Name: idx_system_log_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_system_log_user ON ONLY public.system_log USING btree (user_id);


--
-- TOC entry 3915 (class 1259 OID 16789)
-- Name: idx_transaction_fraud_score; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_transaction_fraud_score ON public.transaction USING btree (fraud_score);


--
-- TOC entry 3916 (class 1259 OID 16786)
-- Name: idx_transaction_order; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_transaction_order ON public.transaction USING btree (order_id);


--
-- TOC entry 3917 (class 1259 OID 16788)
-- Name: idx_transaction_status; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_transaction_status ON public.transaction USING btree (transaction_status);


--
-- TOC entry 3918 (class 1259 OID 16787)
-- Name: idx_transaction_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_transaction_user ON public.transaction USING btree (user_id);


--
-- TOC entry 3857 (class 1259 OID 16550)
-- Name: idx_user_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_user_created_at ON public.user_core USING btree (created_at);


--
-- TOC entry 3858 (class 1259 OID 16549)
-- Name: idx_user_email_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX idx_user_email_active ON public.user_core USING btree (email) WHERE (is_deleted = false);


--
-- TOC entry 3859 (class 1259 OID 16552)
-- Name: idx_user_email_verified; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_user_email_verified ON public.user_core USING btree (email_verified) WHERE (is_deleted = false);


--
-- TOC entry 3860 (class 1259 OID 16551)
-- Name: idx_user_is_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_user_is_active ON public.user_core USING btree (is_active) WHERE (is_deleted = false);


--
-- TOC entry 4013 (class 1259 OID 17370)
-- Name: idx_user_profile_avatar_url; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_user_profile_avatar_url ON public.user_profile USING btree (avatar_url);


--
-- TOC entry 3868 (class 1259 OID 17380)
-- Name: idx_user_role_role_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_user_role_role_user ON public.user_role USING btree (role_id, user_id);


--
-- TOC entry 3861 (class 1259 OID 16548)
-- Name: idx_user_username_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX idx_user_username_active ON public.user_core USING btree (username) WHERE (is_deleted = false);


--
-- TOC entry 3944 (class 1259 OID 16906)
-- Name: idx_violation_log_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_violation_log_created_at ON public.violation_log USING btree (created_at);


--
-- TOC entry 3945 (class 1259 OID 16905)
-- Name: idx_violation_log_user; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_violation_log_user ON public.violation_log USING btree (user_id);


--
-- TOC entry 3896 (class 1259 OID 16664)
-- Name: idx_voucher_code_active; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX idx_voucher_code_active ON public.voucher USING btree (code) WHERE (is_active = true);


--
-- TOC entry 3897 (class 1259 OID 16666)
-- Name: idx_voucher_created_at; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_voucher_created_at ON public.voucher USING btree (created_at);


--
-- TOC entry 3898 (class 1259 OID 16665)
-- Name: idx_voucher_valid_to; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX idx_voucher_valid_to ON public.voucher USING btree (valid_to) WHERE (is_active = true);


--
-- TOC entry 3949 (class 1259 OID 16959)
-- Name: order_day4_new_buyer_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_day4_new_buyer_id_idx ON ONLY public."order" USING btree (buyer_id) WHERE (is_deleted = false);


--
-- TOC entry 3950 (class 1259 OID 16962)
-- Name: order_day4_new_buyer_id_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_day4_new_buyer_id_order_date_idx ON ONLY public."order" USING btree (buyer_id, order_date DESC) WHERE (is_deleted = false);


--
-- TOC entry 3951 (class 1259 OID 16961)
-- Name: order_day4_new_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_day4_new_order_date_idx ON ONLY public."order" USING btree (order_date) WHERE (is_deleted = false);


--
-- TOC entry 3952 (class 1259 OID 16960)
-- Name: order_day4_new_order_status_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_day4_new_order_status_idx ON ONLY public."order" USING btree (order_status) WHERE (is_deleted = false);


--
-- TOC entry 3955 (class 1259 OID 16975)
-- Name: order_h0_buyer_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h0_buyer_id_idx ON public.order_h0 USING btree (buyer_id) WHERE (is_deleted = false);


--
-- TOC entry 3956 (class 1259 OID 16978)
-- Name: order_h0_buyer_id_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h0_buyer_id_order_date_idx ON public.order_h0 USING btree (buyer_id, order_date DESC) WHERE (is_deleted = false);


--
-- TOC entry 3957 (class 1259 OID 16977)
-- Name: order_h0_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h0_order_date_idx ON public.order_h0 USING btree (order_date) WHERE (is_deleted = false);


--
-- TOC entry 3958 (class 1259 OID 16976)
-- Name: order_h0_order_status_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h0_order_status_idx ON public.order_h0 USING btree (order_status) WHERE (is_deleted = false);


--
-- TOC entry 3961 (class 1259 OID 17372)
-- Name: order_h0_voucher_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h0_voucher_id_idx ON public.order_h0 USING btree (voucher_id);


--
-- TOC entry 3962 (class 1259 OID 16993)
-- Name: order_h1_buyer_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h1_buyer_id_idx ON public.order_h1 USING btree (buyer_id) WHERE (is_deleted = false);


--
-- TOC entry 3963 (class 1259 OID 16996)
-- Name: order_h1_buyer_id_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h1_buyer_id_order_date_idx ON public.order_h1 USING btree (buyer_id, order_date DESC) WHERE (is_deleted = false);


--
-- TOC entry 3964 (class 1259 OID 16995)
-- Name: order_h1_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h1_order_date_idx ON public.order_h1 USING btree (order_date) WHERE (is_deleted = false);


--
-- TOC entry 3965 (class 1259 OID 16994)
-- Name: order_h1_order_status_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h1_order_status_idx ON public.order_h1 USING btree (order_status) WHERE (is_deleted = false);


--
-- TOC entry 3968 (class 1259 OID 17373)
-- Name: order_h1_voucher_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h1_voucher_id_idx ON public.order_h1 USING btree (voucher_id);


--
-- TOC entry 3969 (class 1259 OID 17011)
-- Name: order_h2_buyer_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h2_buyer_id_idx ON public.order_h2 USING btree (buyer_id) WHERE (is_deleted = false);


--
-- TOC entry 3970 (class 1259 OID 17014)
-- Name: order_h2_buyer_id_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h2_buyer_id_order_date_idx ON public.order_h2 USING btree (buyer_id, order_date DESC) WHERE (is_deleted = false);


--
-- TOC entry 3971 (class 1259 OID 17013)
-- Name: order_h2_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h2_order_date_idx ON public.order_h2 USING btree (order_date) WHERE (is_deleted = false);


--
-- TOC entry 3972 (class 1259 OID 17012)
-- Name: order_h2_order_status_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h2_order_status_idx ON public.order_h2 USING btree (order_status) WHERE (is_deleted = false);


--
-- TOC entry 3975 (class 1259 OID 17374)
-- Name: order_h2_voucher_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h2_voucher_id_idx ON public.order_h2 USING btree (voucher_id);


--
-- TOC entry 3976 (class 1259 OID 17029)
-- Name: order_h3_buyer_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h3_buyer_id_idx ON public.order_h3 USING btree (buyer_id) WHERE (is_deleted = false);


--
-- TOC entry 3977 (class 1259 OID 17032)
-- Name: order_h3_buyer_id_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h3_buyer_id_order_date_idx ON public.order_h3 USING btree (buyer_id, order_date DESC) WHERE (is_deleted = false);


--
-- TOC entry 3978 (class 1259 OID 17031)
-- Name: order_h3_order_date_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h3_order_date_idx ON public.order_h3 USING btree (order_date) WHERE (is_deleted = false);


--
-- TOC entry 3979 (class 1259 OID 17030)
-- Name: order_h3_order_status_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h3_order_status_idx ON public.order_h3 USING btree (order_status) WHERE (is_deleted = false);


--
-- TOC entry 3982 (class 1259 OID 17375)
-- Name: order_h3_voucher_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX order_h3_voucher_id_idx ON public.order_h3 USING btree (voucher_id);


--
-- TOC entry 3988 (class 1259 OID 17216)
-- Name: system_log_202611_action_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202611_action_idx ON public.system_log_202611 USING btree (action);


--
-- TOC entry 3989 (class 1259 OID 17222)
-- Name: system_log_202611_created_at_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202611_created_at_idx ON public.system_log_202611 USING btree (created_at);


--
-- TOC entry 3992 (class 1259 OID 17210)
-- Name: system_log_202611_user_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202611_user_id_idx ON public.system_log_202611 USING btree (user_id);


--
-- TOC entry 3993 (class 1259 OID 17217)
-- Name: system_log_202612_action_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202612_action_idx ON public.system_log_202612 USING btree (action);


--
-- TOC entry 3994 (class 1259 OID 17223)
-- Name: system_log_202612_created_at_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202612_created_at_idx ON public.system_log_202612 USING btree (created_at);


--
-- TOC entry 3997 (class 1259 OID 17211)
-- Name: system_log_202612_user_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202612_user_id_idx ON public.system_log_202612 USING btree (user_id);


--
-- TOC entry 3998 (class 1259 OID 17218)
-- Name: system_log_202701_action_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202701_action_idx ON public.system_log_202701 USING btree (action);


--
-- TOC entry 3999 (class 1259 OID 17224)
-- Name: system_log_202701_created_at_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202701_created_at_idx ON public.system_log_202701 USING btree (created_at);


--
-- TOC entry 4002 (class 1259 OID 17212)
-- Name: system_log_202701_user_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202701_user_id_idx ON public.system_log_202701 USING btree (user_id);


--
-- TOC entry 4003 (class 1259 OID 17219)
-- Name: system_log_202702_action_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202702_action_idx ON public.system_log_202702 USING btree (action);


--
-- TOC entry 4004 (class 1259 OID 17225)
-- Name: system_log_202702_created_at_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202702_created_at_idx ON public.system_log_202702 USING btree (created_at);


--
-- TOC entry 4007 (class 1259 OID 17213)
-- Name: system_log_202702_user_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_202702_user_id_idx ON public.system_log_202702 USING btree (user_id);


--
-- TOC entry 4008 (class 1259 OID 17220)
-- Name: system_log_default_action_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_default_action_idx ON public.system_log_default USING btree (action);


--
-- TOC entry 4009 (class 1259 OID 17226)
-- Name: system_log_default_created_at_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_default_created_at_idx ON public.system_log_default USING btree (created_at);


--
-- TOC entry 4012 (class 1259 OID 17214)
-- Name: system_log_default_user_id_idx; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE INDEX system_log_default_user_id_idx ON public.system_log_default USING btree (user_id);


--
-- TOC entry 3933 (class 1259 OID 16939)
-- Name: uq_cart_product; Type: INDEX; Schema: public; Owner: bucket_admin
--

CREATE UNIQUE INDEX uq_cart_product ON public.shopping_cart_item USING btree (cart_id, product_id);


--
-- TOC entry 4100 (class 0 OID 0)
-- Name: order_h0_buyer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_idx ATTACH PARTITION public.order_h0_buyer_id_idx;


--
-- TOC entry 4101 (class 0 OID 0)
-- Name: order_h0_buyer_id_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_order_date_idx ATTACH PARTITION public.order_h0_buyer_id_order_date_idx;


--
-- TOC entry 4102 (class 0 OID 0)
-- Name: order_h0_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_date_idx ATTACH PARTITION public.order_h0_order_date_idx;


--
-- TOC entry 4103 (class 0 OID 0)
-- Name: order_h0_order_status_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_status_idx ATTACH PARTITION public.order_h0_order_status_idx;


--
-- TOC entry 4104 (class 0 OID 0)
-- Name: order_h0_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_pkey ATTACH PARTITION public.order_h0_pkey;


--
-- TOC entry 4105 (class 0 OID 0)
-- Name: order_h0_voucher_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_order_voucher_lookup ATTACH PARTITION public.order_h0_voucher_id_idx;


--
-- TOC entry 4106 (class 0 OID 0)
-- Name: order_h1_buyer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_idx ATTACH PARTITION public.order_h1_buyer_id_idx;


--
-- TOC entry 4107 (class 0 OID 0)
-- Name: order_h1_buyer_id_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_order_date_idx ATTACH PARTITION public.order_h1_buyer_id_order_date_idx;


--
-- TOC entry 4108 (class 0 OID 0)
-- Name: order_h1_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_date_idx ATTACH PARTITION public.order_h1_order_date_idx;


--
-- TOC entry 4109 (class 0 OID 0)
-- Name: order_h1_order_status_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_status_idx ATTACH PARTITION public.order_h1_order_status_idx;


--
-- TOC entry 4110 (class 0 OID 0)
-- Name: order_h1_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_pkey ATTACH PARTITION public.order_h1_pkey;


--
-- TOC entry 4111 (class 0 OID 0)
-- Name: order_h1_voucher_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_order_voucher_lookup ATTACH PARTITION public.order_h1_voucher_id_idx;


--
-- TOC entry 4112 (class 0 OID 0)
-- Name: order_h2_buyer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_idx ATTACH PARTITION public.order_h2_buyer_id_idx;


--
-- TOC entry 4113 (class 0 OID 0)
-- Name: order_h2_buyer_id_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_order_date_idx ATTACH PARTITION public.order_h2_buyer_id_order_date_idx;


--
-- TOC entry 4114 (class 0 OID 0)
-- Name: order_h2_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_date_idx ATTACH PARTITION public.order_h2_order_date_idx;


--
-- TOC entry 4115 (class 0 OID 0)
-- Name: order_h2_order_status_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_status_idx ATTACH PARTITION public.order_h2_order_status_idx;


--
-- TOC entry 4116 (class 0 OID 0)
-- Name: order_h2_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_pkey ATTACH PARTITION public.order_h2_pkey;


--
-- TOC entry 4117 (class 0 OID 0)
-- Name: order_h2_voucher_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_order_voucher_lookup ATTACH PARTITION public.order_h2_voucher_id_idx;


--
-- TOC entry 4118 (class 0 OID 0)
-- Name: order_h3_buyer_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_idx ATTACH PARTITION public.order_h3_buyer_id_idx;


--
-- TOC entry 4119 (class 0 OID 0)
-- Name: order_h3_buyer_id_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_buyer_id_order_date_idx ATTACH PARTITION public.order_h3_buyer_id_order_date_idx;


--
-- TOC entry 4120 (class 0 OID 0)
-- Name: order_h3_order_date_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_date_idx ATTACH PARTITION public.order_h3_order_date_idx;


--
-- TOC entry 4121 (class 0 OID 0)
-- Name: order_h3_order_status_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_order_status_idx ATTACH PARTITION public.order_h3_order_status_idx;


--
-- TOC entry 4122 (class 0 OID 0)
-- Name: order_h3_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.order_day4_new_pkey ATTACH PARTITION public.order_h3_pkey;


--
-- TOC entry 4123 (class 0 OID 0)
-- Name: order_h3_voucher_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_order_voucher_lookup ATTACH PARTITION public.order_h3_voucher_id_idx;


--
-- TOC entry 4124 (class 0 OID 0)
-- Name: system_log_202611_action_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_action ATTACH PARTITION public.system_log_202611_action_idx;


--
-- TOC entry 4125 (class 0 OID 0)
-- Name: system_log_202611_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_created_at ATTACH PARTITION public.system_log_202611_created_at_idx;


--
-- TOC entry 4126 (class 0 OID 0)
-- Name: system_log_202611_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.system_log_day4_new_pkey ATTACH PARTITION public.system_log_202611_pkey;


--
-- TOC entry 4127 (class 0 OID 0)
-- Name: system_log_202611_user_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_user ATTACH PARTITION public.system_log_202611_user_id_idx;


--
-- TOC entry 4128 (class 0 OID 0)
-- Name: system_log_202612_action_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_action ATTACH PARTITION public.system_log_202612_action_idx;


--
-- TOC entry 4129 (class 0 OID 0)
-- Name: system_log_202612_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_created_at ATTACH PARTITION public.system_log_202612_created_at_idx;


--
-- TOC entry 4130 (class 0 OID 0)
-- Name: system_log_202612_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.system_log_day4_new_pkey ATTACH PARTITION public.system_log_202612_pkey;


--
-- TOC entry 4131 (class 0 OID 0)
-- Name: system_log_202612_user_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_user ATTACH PARTITION public.system_log_202612_user_id_idx;


--
-- TOC entry 4132 (class 0 OID 0)
-- Name: system_log_202701_action_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_action ATTACH PARTITION public.system_log_202701_action_idx;


--
-- TOC entry 4133 (class 0 OID 0)
-- Name: system_log_202701_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_created_at ATTACH PARTITION public.system_log_202701_created_at_idx;


--
-- TOC entry 4134 (class 0 OID 0)
-- Name: system_log_202701_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.system_log_day4_new_pkey ATTACH PARTITION public.system_log_202701_pkey;


--
-- TOC entry 4135 (class 0 OID 0)
-- Name: system_log_202701_user_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_user ATTACH PARTITION public.system_log_202701_user_id_idx;


--
-- TOC entry 4136 (class 0 OID 0)
-- Name: system_log_202702_action_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_action ATTACH PARTITION public.system_log_202702_action_idx;


--
-- TOC entry 4137 (class 0 OID 0)
-- Name: system_log_202702_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_created_at ATTACH PARTITION public.system_log_202702_created_at_idx;


--
-- TOC entry 4138 (class 0 OID 0)
-- Name: system_log_202702_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.system_log_day4_new_pkey ATTACH PARTITION public.system_log_202702_pkey;


--
-- TOC entry 4139 (class 0 OID 0)
-- Name: system_log_202702_user_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_user ATTACH PARTITION public.system_log_202702_user_id_idx;


--
-- TOC entry 4140 (class 0 OID 0)
-- Name: system_log_default_action_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_action ATTACH PARTITION public.system_log_default_action_idx;


--
-- TOC entry 4141 (class 0 OID 0)
-- Name: system_log_default_created_at_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_created_at ATTACH PARTITION public.system_log_default_created_at_idx;


--
-- TOC entry 4142 (class 0 OID 0)
-- Name: system_log_default_pkey; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.system_log_day4_new_pkey ATTACH PARTITION public.system_log_default_pkey;


--
-- TOC entry 4143 (class 0 OID 0)
-- Name: system_log_default_user_id_idx; Type: INDEX ATTACH; Schema: public; Owner: bucket_admin
--

ALTER INDEX public.idx_system_log_user ATTACH PARTITION public.system_log_default_user_id_idx;


--
-- TOC entry 4186 (class 2620 OID 17682)
-- Name: category bucket_category_event; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER bucket_category_event AFTER UPDATE ON public.category FOR EACH ROW EXECUTE FUNCTION public.core_graph_event('category', 'category_id');


--
-- TOC entry 4184 (class 2620 OID 17683)
-- Name: user_core bucket_user_event; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER bucket_user_event AFTER UPDATE ON public.user_core FOR EACH ROW EXECUTE FUNCTION public.core_graph_event('user', 'user_id');


--
-- TOC entry 4188 (class 2620 OID 17698)
-- Name: product bucket_video_cleanup; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER bucket_video_cleanup AFTER DELETE OR UPDATE OF video_url ON public.product FOR EACH ROW EXECUTE FUNCTION public.queue_bucket_video_cleanup();


--
-- TOC entry 4187 (class 2620 OID 17637)
-- Name: category category_bucket_event; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER category_bucket_event AFTER UPDATE ON public.category FOR EACH ROW EXECUTE FUNCTION public.reference_bucket_event('category', 'category_id');


--
-- TOC entry 4201 (class 2620 OID 17559)
-- Name: order graph_order; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER graph_order AFTER INSERT OR UPDATE ON public."order" FOR EACH ROW EXECUTE FUNCTION public.core_graph_event('order', 'order_id');


--
-- TOC entry 4197 (class 2620 OID 17564)
-- Name: review graph_review; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER graph_review AFTER INSERT OR DELETE OR UPDATE ON public.review FOR EACH ROW EXECUTE FUNCTION public.core_graph_event('review', 'review_id');


--
-- TOC entry 4204 (class 2620 OID 17367)
-- Name: user_profile queue_avatar_cleanup; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER queue_avatar_cleanup AFTER UPDATE OF avatar_url ON public.user_profile FOR EACH ROW EXECUTE FUNCTION public.queue_unlinked_media();


--
-- TOC entry 4191 (class 2620 OID 17366)
-- Name: product_image queue_product_image_cleanup; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER queue_product_image_cleanup AFTER DELETE OR UPDATE OF image_url ON public.product_image FOR EACH ROW EXECUTE FUNCTION public.queue_unlinked_media();


--
-- TOC entry 4202 (class 2620 OID 17330)
-- Name: order trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public."order" FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('order', 'order_id');


--
-- TOC entry 4194 (class 2620 OID 17335)
-- Name: order_detail trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.order_detail FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('order_detail', 'order_detail_id');


--
-- TOC entry 4189 (class 2620 OID 17328)
-- Name: product trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.product FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('product', 'product_id');


--
-- TOC entry 4192 (class 2620 OID 17329)
-- Name: product_image trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.product_image FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('product_image', 'image_id');


--
-- TOC entry 4198 (class 2620 OID 17338)
-- Name: review trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.review FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('review', 'review_id');


--
-- TOC entry 4199 (class 2620 OID 17346)
-- Name: system_feedback trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.system_feedback FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('system_feedback', 'feedback_id');


--
-- TOC entry 4203 (class 2620 OID 17339)
-- Name: system_log trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.system_log FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('system_log', 'log_id');


--
-- TOC entry 4196 (class 2620 OID 17336)
-- Name: transaction trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.transaction FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('transaction', 'transaction_id');


--
-- TOC entry 4200 (class 2620 OID 17345)
-- Name: violation_log trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.violation_log FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('violation_log', 'log_id');


--
-- TOC entry 4193 (class 2620 OID 17337)
-- Name: voucher trg_etl_capture; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_etl_capture AFTER INSERT OR DELETE OR UPDATE ON public.voucher FOR EACH ROW EXECUTE FUNCTION public.etl_capture_change('voucher', 'voucher_id');


--
-- TOC entry 4195 (class 2620 OID 16914)
-- Name: order_detail trg_no_self_buying; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_no_self_buying BEFORE INSERT ON public.order_detail FOR EACH ROW EXECUTE FUNCTION public.check_no_self_buying();


--
-- TOC entry 4190 (class 2620 OID 16929)
-- Name: product trg_update_product_status; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER trg_update_product_status BEFORE UPDATE ON public.product FOR EACH ROW WHEN ((old.quantity <> new.quantity)) EXECUTE FUNCTION public.update_product_status_on_quantity();


--
-- TOC entry 4185 (class 2620 OID 17638)
-- Name: user_core user_bucket_event; Type: TRIGGER; Schema: public; Owner: bucket_admin
--

CREATE TRIGGER user_bucket_event AFTER UPDATE OF username, is_active, is_deleted ON public.user_core FOR EACH ROW EXECUTE FUNCTION public.reference_bucket_event('user', 'user_id');


--
-- TOC entry 4172 (class 2606 OID 17416)
-- Name: app_delivery app_delivery_event_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.app_delivery
    ADD CONSTRAINT app_delivery_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.app_event(event_id);


--
-- TOC entry 4173 (class 2606 OID 17445)
-- Name: bucket_assignment bucket_assignment_owner_site_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.bucket_assignment
    ADD CONSTRAINT bucket_assignment_owner_site_id_fkey FOREIGN KEY (owner_site_id) REFERENCES public.site_registry(site_id);


--
-- TOC entry 4158 (class 2606 OID 17544)
-- Name: shopping_cart_item cart_directory_fk; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart_item
    ADD CONSTRAINT cart_directory_fk FOREIGN KEY (product_id) REFERENCES public.catalogue_directory(product_id);


--
-- TOC entry 4176 (class 2606 OID 17483)
-- Name: catalogue_directory catalogue_directory_bucket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.catalogue_directory
    ADD CONSTRAINT catalogue_directory_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES public.bucket_assignment(bucket_id);


--
-- TOC entry 4177 (class 2606 OID 17478)
-- Name: catalogue_directory catalogue_directory_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.catalogue_directory
    ADD CONSTRAINT catalogue_directory_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4146 (class 2606 OID 16582)
-- Name: category category_parent_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.category
    ADD CONSTRAINT category_parent_id_fkey FOREIGN KEY (parent_id) REFERENCES public.category(category_id);


--
-- TOC entry 4178 (class 2606 OID 17534)
-- Name: commerce_operation commerce_operation_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.commerce_operation
    ADD CONSTRAINT commerce_operation_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4151 (class 2606 OID 16689)
-- Name: contact_info contact_info_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.contact_info
    ADD CONSTRAINT contact_info_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4164 (class 2606 OID 17035)
-- Name: order order_buyer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE public."order"
    ADD CONSTRAINT order_buyer_id_fkey FOREIGN KEY (buyer_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4165 (class 2606 OID 17052)
-- Name: order order_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE public."order"
    ADD CONSTRAINT order_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contact_info(contact_id);


--
-- TOC entry 4152 (class 2606 OID 17539)
-- Name: order_detail order_detail_directory_fk; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_detail
    ADD CONSTRAINT order_detail_directory_fk FOREIGN KEY (product_id) REFERENCES public.catalogue_directory(product_id);


--
-- TOC entry 4153 (class 2606 OID 17103)
-- Name: order_detail order_detail_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_detail
    ADD CONSTRAINT order_detail_order_id_fkey FOREIGN KEY (order_id) REFERENCES public."order"(order_id);


--
-- TOC entry 4180 (class 2606 OID 17631)
-- Name: order_fulfillment order_fulfillment_bucket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_fulfillment
    ADD CONSTRAINT order_fulfillment_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES public.bucket_assignment(bucket_id);


--
-- TOC entry 4181 (class 2606 OID 17609)
-- Name: order_fulfillment order_fulfillment_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_fulfillment
    ADD CONSTRAINT order_fulfillment_order_id_fkey FOREIGN KEY (order_id) REFERENCES public."order"(order_id);


--
-- TOC entry 4182 (class 2606 OID 17626)
-- Name: order_fulfillment order_fulfillment_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.order_fulfillment
    ADD CONSTRAINT order_fulfillment_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4166 (class 2606 OID 17069)
-- Name: order order_payment_method_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE public."order"
    ADD CONSTRAINT order_payment_method_id_fkey FOREIGN KEY (payment_method_id) REFERENCES public.payment_method(payment_method_id);


--
-- TOC entry 4167 (class 2606 OID 17086)
-- Name: order order_voucher_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE public."order"
    ADD CONSTRAINT order_voucher_id_fkey FOREIGN KEY (voucher_id) REFERENCES public.voucher(voucher_id);


--
-- TOC entry 4179 (class 2606 OID 17585)
-- Name: payment_intent payment_intent_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.payment_intent
    ADD CONSTRAINT payment_intent_order_id_fkey FOREIGN KEY (order_id) REFERENCES public."order"(order_id);


--
-- TOC entry 4147 (class 2606 OID 16621)
-- Name: product product_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.user_core(user_id);


--
-- TOC entry 4148 (class 2606 OID 16616)
-- Name: product product_category_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_category_id_fkey FOREIGN KEY (category_id) REFERENCES public.category(category_id);


--
-- TOC entry 4150 (class 2606 OID 16644)
-- Name: product_image product_image_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product_image
    ADD CONSTRAINT product_image_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.product(product_id) ON DELETE CASCADE;


--
-- TOC entry 4149 (class 2606 OID 16611)
-- Name: product product_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.product
    ADD CONSTRAINT product_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4160 (class 2606 OID 16845)
-- Name: review review_buyer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_buyer_id_fkey FOREIGN KEY (buyer_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4161 (class 2606 OID 17549)
-- Name: review review_directory_fk; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_directory_fk FOREIGN KEY (product_id) REFERENCES public.catalogue_directory(product_id);


--
-- TOC entry 4183 (class 2606 OID 17668)
-- Name: seed_manifest seed_manifest_run_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seed_manifest
    ADD CONSTRAINT seed_manifest_run_id_fkey FOREIGN KEY (run_id) REFERENCES public.seed_runs(run_id);


--
-- TOC entry 4174 (class 2606 OID 17460)
-- Name: seller_bucket seller_bucket_bucket_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seller_bucket
    ADD CONSTRAINT seller_bucket_bucket_id_fkey FOREIGN KEY (bucket_id) REFERENCES public.bucket_assignment(bucket_id);


--
-- TOC entry 4175 (class 2606 OID 17455)
-- Name: seller_bucket seller_bucket_seller_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.seller_bucket
    ADD CONSTRAINT seller_bucket_seller_id_fkey FOREIGN KEY (seller_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4159 (class 2606 OID 16814)
-- Name: shopping_cart_item shopping_cart_item_cart_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart_item
    ADD CONSTRAINT shopping_cart_item_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.shopping_cart(cart_id);


--
-- TOC entry 4157 (class 2606 OID 16800)
-- Name: shopping_cart shopping_cart_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.shopping_cart
    ADD CONSTRAINT shopping_cart_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4162 (class 2606 OID 16882)
-- Name: system_feedback system_feedback_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.system_feedback
    ADD CONSTRAINT system_feedback_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id) ON DELETE SET NULL;


--
-- TOC entry 4168 (class 2606 OID 17189)
-- Name: system_log system_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE public.system_log
    ADD CONSTRAINT system_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4154 (class 2606 OID 17120)
-- Name: transaction transaction_order_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_order_id_fkey FOREIGN KEY (order_id) REFERENCES public."order"(order_id) ON DELETE CASCADE;


--
-- TOC entry 4155 (class 2606 OID 16781)
-- Name: transaction transaction_payment_method_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_payment_method_id_fkey FOREIGN KEY (payment_method_id) REFERENCES public.payment_method(payment_method_id);


--
-- TOC entry 4156 (class 2606 OID 16776)
-- Name: transaction transaction_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.transaction
    ADD CONSTRAINT transaction_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4169 (class 2606 OID 17239)
-- Name: user_profile user_profile_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_profile
    ADD CONSTRAINT user_profile_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id) ON DELETE CASCADE;


--
-- TOC entry 4144 (class 2606 OID 16563)
-- Name: user_role user_role_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_role
    ADD CONSTRAINT user_role_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.role(role_id);


--
-- TOC entry 4145 (class 2606 OID 16558)
-- Name: user_role user_role_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_role
    ADD CONSTRAINT user_role_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4170 (class 2606 OID 17253)
-- Name: user_secret user_secret_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_secret
    ADD CONSTRAINT user_secret_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id) ON DELETE CASCADE;


--
-- TOC entry 4171 (class 2606 OID 17264)
-- Name: user_wallet user_wallet_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.user_wallet
    ADD CONSTRAINT user_wallet_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id) ON DELETE CASCADE;


--
-- TOC entry 4163 (class 2606 OID 16900)
-- Name: violation_log violation_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: bucket_admin
--

ALTER TABLE ONLY public.violation_log
    ADD CONSTRAINT violation_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_core(user_id);


--
-- TOC entry 4355 (class 0 OID 0)
-- Dependencies: 286
-- Name: TABLE bucket_assignment; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_assignment TO bucket_app;


--
-- TOC entry 4356 (class 0 OID 0)
-- Dependencies: 288
-- Name: TABLE catalogue_directory; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.catalogue_directory TO bucket_app;


--
-- TOC entry 4357 (class 0 OID 0)
-- Dependencies: 284
-- Name: TABLE app_delivery; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.app_delivery TO bucket_app;


--
-- TOC entry 4358 (class 0 OID 0)
-- Dependencies: 283
-- Name: TABLE app_event; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.app_event TO bucket_app;


--
-- TOC entry 4360 (class 0 OID 0)
-- Dependencies: 282
-- Name: SEQUENCE app_event_event_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.app_event_event_id_seq TO bucket_app;


--
-- TOC entry 4361 (class 0 OID 0)
-- Dependencies: 294
-- Name: TABLE bucket_extension; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_extension TO bucket_app;


--
-- TOC entry 4362 (class 0 OID 0)
-- Dependencies: 311
-- Name: TABLE bucket_index_release; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_index_release TO bucket_app;


--
-- TOC entry 4363 (class 0 OID 0)
-- Dependencies: 281
-- Name: TABLE bucket_installation; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_installation TO bucket_app;


--
-- TOC entry 4364 (class 0 OID 0)
-- Dependencies: 292
-- Name: TABLE bucket_moves; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_moves TO bucket_app;


--
-- TOC entry 4365 (class 0 OID 0)
-- Dependencies: 300
-- Name: TABLE bucket_worker_state; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.bucket_worker_state TO bucket_app;


--
-- TOC entry 4366 (class 0 OID 0)
-- Dependencies: 231
-- Name: TABLE category; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.category TO bucket_app;


--
-- TOC entry 4368 (class 0 OID 0)
-- Dependencies: 230
-- Name: SEQUENCE category_category_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.category_category_id_seq TO bucket_app;


--
-- TOC entry 4369 (class 0 OID 0)
-- Dependencies: 293
-- Name: TABLE commerce_operation; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.commerce_operation TO bucket_app;


--
-- TOC entry 4370 (class 0 OID 0)
-- Dependencies: 241
-- Name: TABLE contact_info; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_info TO bucket_app;


--
-- TOC entry 4372 (class 0 OID 0)
-- Dependencies: 240
-- Name: SEQUENCE contact_info_contact_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.contact_info_contact_id_seq TO bucket_app;


--
-- TOC entry 4373 (class 0 OID 0)
-- Dependencies: 275
-- Name: TABLE etl_outbox; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.etl_outbox TO bucket_app;


--
-- TOC entry 4375 (class 0 OID 0)
-- Dependencies: 274
-- Name: SEQUENCE etl_outbox_event_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.etl_outbox_event_id_seq TO bucket_app;


--
-- TOC entry 4376 (class 0 OID 0)
-- Dependencies: 276
-- Name: TABLE etl_runs; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.etl_runs TO bucket_app;


--
-- TOC entry 4377 (class 0 OID 0)
-- Dependencies: 277
-- Name: TABLE etl_state; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.etl_state TO bucket_app;


--
-- TOC entry 4378 (class 0 OID 0)
-- Dependencies: 273
-- Name: TABLE etl_time_origin; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.etl_time_origin TO bucket_app;


--
-- TOC entry 4379 (class 0 OID 0)
-- Dependencies: 289
-- Name: TABLE global_id_allocator; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.global_id_allocator TO bucket_app;


--
-- TOC entry 4380 (class 0 OID 0)
-- Dependencies: 298
-- Name: TABLE graph_projection_state; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.graph_projection_state TO bucket_app;


--
-- TOC entry 4381 (class 0 OID 0)
-- Dependencies: 280
-- Name: TABLE media_deletions; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.media_deletions TO bucket_app;


--
-- TOC entry 4383 (class 0 OID 0)
-- Dependencies: 279
-- Name: SEQUENCE media_deletions_deletion_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.media_deletions_deletion_id_seq TO bucket_app;


--
-- TOC entry 4384 (class 0 OID 0)
-- Dependencies: 297
-- Name: TABLE migration_import; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.migration_import TO bucket_app;


--
-- TOC entry 4385 (class 0 OID 0)
-- Dependencies: 258
-- Name: TABLE "order"; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public."order" TO bucket_app;


--
-- TOC entry 4386 (class 0 OID 0)
-- Dependencies: 244
-- Name: TABLE order_detail; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_detail TO bucket_app;


--
-- TOC entry 4388 (class 0 OID 0)
-- Dependencies: 243
-- Name: SEQUENCE order_detail_order_detail_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.order_detail_order_detail_id_seq TO bucket_app;


--
-- TOC entry 4389 (class 0 OID 0)
-- Dependencies: 296
-- Name: TABLE order_fulfillment; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_fulfillment TO bucket_app;


--
-- TOC entry 4391 (class 0 OID 0)
-- Dependencies: 242
-- Name: SEQUENCE order_order_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.order_order_id_seq TO bucket_app;


--
-- TOC entry 4392 (class 0 OID 0)
-- Dependencies: 259
-- Name: TABLE order_h0; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_h0 TO bucket_app;


--
-- TOC entry 4393 (class 0 OID 0)
-- Dependencies: 260
-- Name: TABLE order_h1; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_h1 TO bucket_app;


--
-- TOC entry 4394 (class 0 OID 0)
-- Dependencies: 261
-- Name: TABLE order_h2; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_h2 TO bucket_app;


--
-- TOC entry 4395 (class 0 OID 0)
-- Dependencies: 262
-- Name: TABLE order_h3; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.order_h3 TO bucket_app;


--
-- TOC entry 4396 (class 0 OID 0)
-- Dependencies: 295
-- Name: TABLE payment_intent; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.payment_intent TO bucket_app;


--
-- TOC entry 4397 (class 0 OID 0)
-- Dependencies: 239
-- Name: TABLE payment_method; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.payment_method TO bucket_app;


--
-- TOC entry 4399 (class 0 OID 0)
-- Dependencies: 238
-- Name: SEQUENCE payment_method_payment_method_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.payment_method_payment_method_id_seq TO bucket_app;


--
-- TOC entry 4400 (class 0 OID 0)
-- Dependencies: 233
-- Name: TABLE product; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.product TO bucket_app;


--
-- TOC entry 4401 (class 0 OID 0)
-- Dependencies: 235
-- Name: TABLE product_image; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.product_image TO bucket_app;


--
-- TOC entry 4403 (class 0 OID 0)
-- Dependencies: 234
-- Name: SEQUENCE product_image_image_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.product_image_image_id_seq TO bucket_app;


--
-- TOC entry 4405 (class 0 OID 0)
-- Dependencies: 232
-- Name: SEQUENCE product_product_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.product_product_id_seq TO bucket_app;


--
-- TOC entry 4406 (class 0 OID 0)
-- Dependencies: 278
-- Name: TABLE report_daily_sales; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.report_daily_sales TO bucket_app;


--
-- TOC entry 4407 (class 0 OID 0)
-- Dependencies: 252
-- Name: TABLE review; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.review TO bucket_app;


--
-- TOC entry 4409 (class 0 OID 0)
-- Dependencies: 251
-- Name: SEQUENCE review_review_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.review_review_id_seq TO bucket_app;


--
-- TOC entry 4410 (class 0 OID 0)
-- Dependencies: 226
-- Name: TABLE role; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.role TO bucket_app;


--
-- TOC entry 4412 (class 0 OID 0)
-- Dependencies: 225
-- Name: SEQUENCE role_role_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.role_role_id_seq TO bucket_app;


--
-- TOC entry 4413 (class 0 OID 0)
-- Dependencies: 291
-- Name: TABLE seed_entities; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.seed_entities TO bucket_app;


--
-- TOC entry 4414 (class 0 OID 0)
-- Dependencies: 299
-- Name: TABLE seed_manifest; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.seed_manifest TO bucket_app;


--
-- TOC entry 4415 (class 0 OID 0)
-- Dependencies: 290
-- Name: TABLE seed_runs; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.seed_runs TO bucket_app;


--
-- TOC entry 4416 (class 0 OID 0)
-- Dependencies: 287
-- Name: TABLE seller_bucket; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.seller_bucket TO bucket_app;


--
-- TOC entry 4417 (class 0 OID 0)
-- Dependencies: 248
-- Name: TABLE shopping_cart; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.shopping_cart TO bucket_app;


--
-- TOC entry 4419 (class 0 OID 0)
-- Dependencies: 247
-- Name: SEQUENCE shopping_cart_cart_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.shopping_cart_cart_id_seq TO bucket_app;


--
-- TOC entry 4420 (class 0 OID 0)
-- Dependencies: 250
-- Name: TABLE shopping_cart_item; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.shopping_cart_item TO bucket_app;


--
-- TOC entry 4422 (class 0 OID 0)
-- Dependencies: 249
-- Name: SEQUENCE shopping_cart_item_cart_item_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.shopping_cart_item_cart_item_id_seq TO bucket_app;


--
-- TOC entry 4423 (class 0 OID 0)
-- Dependencies: 285
-- Name: TABLE site_registry; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.site_registry TO bucket_app;


--
-- TOC entry 4424 (class 0 OID 0)
-- Dependencies: 255
-- Name: TABLE system_feedback; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_feedback TO bucket_app;


--
-- TOC entry 4426 (class 0 OID 0)
-- Dependencies: 254
-- Name: SEQUENCE system_feedback_feedback_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.system_feedback_feedback_id_seq TO bucket_app;


--
-- TOC entry 4427 (class 0 OID 0)
-- Dependencies: 263
-- Name: TABLE system_log; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log TO bucket_app;


--
-- TOC entry 4429 (class 0 OID 0)
-- Dependencies: 253
-- Name: SEQUENCE system_log_log_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.system_log_log_id_seq TO bucket_app;


--
-- TOC entry 4430 (class 0 OID 0)
-- Dependencies: 264
-- Name: TABLE system_log_202611; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log_202611 TO bucket_app;


--
-- TOC entry 4431 (class 0 OID 0)
-- Dependencies: 265
-- Name: TABLE system_log_202612; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log_202612 TO bucket_app;


--
-- TOC entry 4432 (class 0 OID 0)
-- Dependencies: 266
-- Name: TABLE system_log_202701; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log_202701 TO bucket_app;


--
-- TOC entry 4433 (class 0 OID 0)
-- Dependencies: 267
-- Name: TABLE system_log_202702; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log_202702 TO bucket_app;


--
-- TOC entry 4434 (class 0 OID 0)
-- Dependencies: 268
-- Name: TABLE system_log_default; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.system_log_default TO bucket_app;


--
-- TOC entry 4435 (class 0 OID 0)
-- Dependencies: 246
-- Name: TABLE transaction; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.transaction TO bucket_app;


--
-- TOC entry 4437 (class 0 OID 0)
-- Dependencies: 245
-- Name: SEQUENCE transaction_transaction_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.transaction_transaction_id_seq TO bucket_app;


--
-- TOC entry 4438 (class 0 OID 0)
-- Dependencies: 228
-- Name: TABLE user_core; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_core TO bucket_app;


--
-- TOC entry 4439 (class 0 OID 0)
-- Dependencies: 269
-- Name: TABLE user_profile; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_profile TO bucket_app;


--
-- TOC entry 4440 (class 0 OID 0)
-- Dependencies: 229
-- Name: TABLE user_role; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_role TO bucket_app;


--
-- TOC entry 4441 (class 0 OID 0)
-- Dependencies: 270
-- Name: TABLE user_secret; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_secret TO bucket_app;


--
-- TOC entry 4443 (class 0 OID 0)
-- Dependencies: 227
-- Name: SEQUENCE user_user_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.user_user_id_seq TO bucket_app;


--
-- TOC entry 4444 (class 0 OID 0)
-- Dependencies: 271
-- Name: TABLE user_wallet; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_wallet TO bucket_app;


--
-- TOC entry 4445 (class 0 OID 0)
-- Dependencies: 257
-- Name: TABLE violation_log; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.violation_log TO bucket_app;


--
-- TOC entry 4447 (class 0 OID 0)
-- Dependencies: 256
-- Name: SEQUENCE violation_log_log_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.violation_log_log_id_seq TO bucket_app;


--
-- TOC entry 4448 (class 0 OID 0)
-- Dependencies: 237
-- Name: TABLE voucher; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.voucher TO bucket_app;


--
-- TOC entry 4450 (class 0 OID 0)
-- Dependencies: 236
-- Name: SEQUENCE voucher_voucher_id_seq; Type: ACL; Schema: public; Owner: bucket_admin
--

GRANT SELECT,USAGE ON SEQUENCE public.voucher_voucher_id_seq TO bucket_app;


-- Completed on 2026-12-01 15:00:21 +07

--
-- PostgreSQL database dump complete
--

\unrestrict wVfqhOW1mfgCAZ4d9jPVeC1qI9PQu9MV8QcVRckEzXpkc7lfBbafS3Za1Oit8hS

