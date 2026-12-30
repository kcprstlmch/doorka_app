import {test} from 'node:test';
import assert from 'node:assert/strict';
import {allowAdmin} from './access.mjs';
const actor = {id:'fixture', email_confirmed_at:'confirmed'};
const verified = {sub:actor.id, aal:'aal2'};
test('admin requires server designation and two factors', () => {
  assert.equal(allowAdmin(actor,verified,'other, fixture'),true);
  assert.equal(allowAdmin({...actor, app_metadata:{doorka_admin:true}},verified),true);
  assert.equal(allowAdmin({...actor, role:'admin', user_metadata:{doorka_admin:true}},verified),false);
  for (const claims of [null, {}, {...verified,aal:'aal1'}, {...verified,sub:'other'}])
    assert.equal(allowAdmin(actor,claims,'fixture'),false);
  for(const user of [null, {...actor,is_anonymous:true}, {...actor,email_confirmed_at:null}])
    assert.equal(allowAdmin(user,verified,'fixture'),false);
});
