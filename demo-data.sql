-- Made-up calls for the demo. No real customer, company or quote is in this
-- file. It fills the same tables the real loader and the AI step fill, on an
-- empty copy of the database, so the demo runs the real search and grouping.

insert into cs_calls (id, attio_recording_id, attio_meeting_id, attio_company_id, title, started_at, recording_url, raw_meeting, raw_recording) values
  ('00000000-0000-4000-8000-000000000001', 'demo-rec-1', 'demo-meet-1', 'demo-shop-1', 'Demo shop 1 intro call',      '2026-11-03 16:00+00', 'https://example.com/demo-call-1', '{}', '{}'),
  ('00000000-0000-4000-8000-000000000002', 'demo-rec-2', 'demo-meet-2', 'demo-shop-2', 'Demo shop 2 onboarding call', '2026-11-10 17:00+00', 'https://example.com/demo-call-2', '{}', '{}'),
  ('00000000-0000-4000-8000-000000000003', 'demo-rec-3', 'demo-meet-3', 'demo-shop-3', 'Demo shop 3 pricing call',    '2026-11-17 18:30+00', 'https://example.com/demo-call-3', '{}', '{}'),
  ('00000000-0000-4000-8000-000000000004', 'demo-rec-4', 'demo-meet-4', 'demo-shop-4', 'Demo shop 4 check-in',        '2026-11-24 15:00+00', 'https://example.com/demo-call-4', '{}', '{}'),
  ('00000000-0000-4000-8000-000000000005', 'demo-rec-5', 'demo-meet-5', 'demo-shop-5', 'Demo shop 5 intro call',      '2026-12-01 20:00+00', 'https://example.com/demo-call-5', '{}', '{}'),
  ('00000000-0000-4000-8000-000000000006', 'demo-rec-6', 'demo-meet-6', 'demo-shop-1', 'Demo shop 1 follow-up',       '2026-12-08 16:30+00', 'https://example.com/demo-call-6', '{}', '{}');

insert into cs_call_passages (id, call_id, seq, start_sec, end_sec, text, word_count)
select id::uuid, call_id::uuid, seq, start_sec, start_sec + 45, text,
  array_length(regexp_split_to_array(trim(text), '\s+'), 1)
from (values
  ('00000000-0000-4000-8000-000000000101', '00000000-0000-4000-8000-000000000001', 0, 62,
   E'Customer: Most of what we sell is channel letters, but about a third of our jobs are monument signs. Right now I can''t mock up a monument sign in the app, so those quotes still go through our designer.\nVuely: Got it. How long does a monument mockup take your designer today?\nCustomer: Two or three days, and the customer has usually called another shop by then.'),
  ('00000000-0000-4000-8000-000000000102', '00000000-0000-4000-8000-000000000001', 1, 410,
   E'Customer: The night view is what sold my last job. The owner saw the letters lit up on his own building and signed that afternoon.\nVuely: That''s great to hear.\nCustomer: The slow part is still the survey. Measuring a storefront takes two of us and a ladder, and we drive back if we miss a number.'),
  ('00000000-0000-4000-8000-000000000103', '00000000-0000-4000-8000-000000000002', 0, 95,
   E'Customer: Can I add my installer and my salesperson, or is it one login?\nVuely: You can invite teammates from Settings, and each one gets their own login.\nCustomer: Good. The other thing is monument signs. We need monument sign mockups in the app, because half our leads this fall were monuments.'),
  ('00000000-0000-4000-8000-000000000104', '00000000-0000-4000-8000-000000000002', 1, 530,
   E'Customer: A lot of our surveys are out in the county where there''s no cell service. The app wouldn''t load at the site, so I took photos on my phone and typed it all in later.\nVuely: So you''d want to do the survey with no signal and have it sync later?\nCustomer: Yes. And twice last week a photo upload just spun and never finished.'),
  ('00000000-0000-4000-8000-000000000105', '00000000-0000-4000-8000-000000000003', 0, 120,
   E'Customer: Honestly the monthly price is high for a shop our size. We do maybe ten quotes a month.\nVuely: Understood. What would make it worth it for you?\nCustomer: If the quote went straight into QuickBooks. Today I type every price twice, once in the proposal and once in our accounting software.'),
  ('00000000-0000-4000-8000-000000000106', '00000000-0000-4000-8000-000000000003', 1, 600,
   E'Customer: We also get asked for monument and pylon signs all the time. Can the app do a monument sign mockup yet?\nVuely: Not yet. Today it handles signs mounted on a building.\nCustomer: That''s the one thing that would get my whole team using it.'),
  ('00000000-0000-4000-8000-000000000107', '00000000-0000-4000-8000-000000000004', 0, 80,
   E'Customer: My guys love the night view. Customers finally understand what halo lit means.\nVuely: Glad it''s landing.\nCustomer: Where we lose time is out in the field. Measuring a building takes two people and a ladder, and there''s no cell service at half our rural sites, so the app won''t open.'),
  ('00000000-0000-4000-8000-000000000108', '00000000-0000-4000-8000-000000000004', 1, 480,
   E'Customer: One more thing for the office. Our bookkeeper wants prices sent to our accounting software so she isn''t typing quotes in by hand.\nVuely: Which accounting software do you use?\nCustomer: QuickBooks Online.'),
  ('00000000-0000-4000-8000-000000000109', '00000000-0000-4000-8000-000000000005', 0, 70,
   E'Customer: Two questions before we sign up. Can I add more people from my team later?\nVuely: Yes, you can invite teammates any time.\nCustomer: And does it do monument signs? We''d want to mock up monument signs in the app the same way we do channel letters.'),
  ('00000000-0000-4000-8000-000000000110', '00000000-0000-4000-8000-000000000005', 1, 390,
   E'Customer: I tried it on a survey Tuesday. No cell service out there, so I couldn''t use the app on site at all.\nVuely: That''s good to know. Did the photos come through once you were back?\nCustomer: Most of them. One photo upload spun for ten minutes and never finished, so I sent it again from the office.'),
  ('00000000-0000-4000-8000-000000000111', '00000000-0000-4000-8000-000000000006', 0, 55,
   E'Customer: Following up on monuments. We lost another job last week because I couldn''t mock up a monument sign in the app and the designer was out.\nVuely: I''m sorry to hear that. I''ll pass it to the team.\nCustomer: If monuments were in, I''d move every salesperson onto it.')
) as passage(id, call_id, seq, start_sec, text);

-- What the AI step writes: one sentence, the customer's words, and where.
insert into cs_customer_insights (source_call_id, source_passage_id, quote_start_sec, type, text, quote, in_product, urgency)
select passage.call_id, passage.id, passage.start_sec, insight.type, insight.text, insight.quote, insight.in_product, insight.urgency
from (values
  (101, 'feature_request',   'Wants to mock up monument signs in the app.',                     'I can''t mock up a monument sign in the app',            'no',      'wants'),
  (102, 'praise',            'The night view of a sign helped close a job.',                    'The night view is what sold my last job',                 'yes',     'mention'),
  (102, 'workflow_pain',     'Measuring a storefront takes two people and a ladder.',           'Measuring a storefront takes two of us and a ladder',     'unclear', 'wants'),
  (103, 'reusable_question', 'Asked whether teammates can be added to the account.',            'Can I add my installer and my salesperson',               'yes',     'mention'),
  (103, 'feature_request',   'Needs monument sign mockups in the app.',                         'We need monument sign mockups in the app',                'no',      'wants'),
  (104, 'feature_request',   'Wants to do site surveys with no cell service.',                  'there''s no cell service',                                'no',      'blocker'),
  (104, 'bug',               'Photo uploads sometimes spin and never finish.',                  'a photo upload just spun and never finished',             'yes',     'wants'),
  (105, 'objection',         'Says the monthly price is high for a small shop.',                'the monthly price is high for a shop our size',           'unclear', 'mention'),
  (105, 'feature_request',   'Wants quotes to go straight into their accounting software.',     'If the quote went straight into QuickBooks',              'no',      'wants'),
  (106, 'feature_request',   'Asked for monument and pylon sign mockups in the app.',           'Can the app do a monument sign mockup yet',               'no',      'blocker'),
  (107, 'praise',            'Customers understand lighting options from the night view.',      'My guys love the night view',                             'yes',     'mention'),
  (107, 'workflow_pain',     'Measuring a building takes two people and a ladder.',             'Measuring a building takes two people and a ladder',      'unclear', 'wants'),
  (107, 'feature_request',   'Needs the app to work with no cell service at rural sites.',      'there''s no cell service at half our rural sites',        'no',      'blocker'),
  (108, 'feature_request',   'Wants prices sent to their accounting software.',                 'wants prices sent to our accounting software',            'no',      'wants'),
  (109, 'reusable_question', 'Asked whether more teammates can be added later.',                'Can I add more people from my team later',                'yes',     'mention'),
  (109, 'feature_request',   'Wants to mock up monument signs in the app.',                     'We''d want to mock up monument signs in the app',         'no',      'wants'),
  (110, 'feature_request',   'Could not use the app on a site survey with no cell service.',    'No cell service out there',                               'no',      'blocker'),
  (110, 'bug',               'A photo upload spun and never finished.',                         'One photo upload spun for ten minutes and never finished', 'yes',     'wants'),
  (111, 'feature_request',   'Lost a job because monument signs can''t be mocked up in the app.', 'I couldn''t mock up a monument sign in the app',        'no',      'blocker')
) as insight(passage_no, type, text, quote, in_product, urgency)
join cs_call_passages passage
  on passage.id = ('00000000-0000-4000-8000-000000000' || insight.passage_no)::uuid;
