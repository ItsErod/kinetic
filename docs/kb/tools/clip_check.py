#!/usr/bin/env python3
# KINETIC clip_check: ground contact and loop metrics for any rig clip glb (19 bone soldier_body rig, in place, 30 fps), e.g. sprint, k04 zipline.
# Usage: python3 clip_check.py <clip.glb> [more.glb ...] [--speed 9.4] [--rate 1.6] [--contact 0.02] [--json out.json]
#   --speed  game ground speed in m/s the clip is played at (0 = standing or hanging clip, no travel)
#   --rate   playback rate the game uses at that speed (CLIP_SPEED scale, capped at 1.6); the clip root then travels speed/rate m per clip second
# Metrics (floor is y = 0 in clip space, forward is -Z):
#   slide_cm_per_contact: horizontal world travel of the planted sole point summed over each contact, in cm (target near zero), per foot: mean and max
#   slide_mps_game: median planted sole speed in game time (m/s)
#   lowest_sole_m: lowest boot sole point over the whole clip (negative = through the floor); planted_sole_mean_m: mean height of the planted sole point (float)
#   lowest_any_m: lowest point of any joint or sole corner; hips_y_m: hips height range; loop seam: first to last frame pose match
# Boot sole corners come from soldier_body.gd (rubber sole box: centre (0,-0.045,-0.048), size (0.106,0.024,0.275) in foot bone space).
import sys, os, json, struct, argparse
import numpy as np
RIG = ['Hips','Spine','Chest','Neck','Head','LeftShoulder','LeftUpperArm','LeftLowerArm','LeftHand','RightShoulder','RightUpperArm','RightLowerArm','RightHand',
       'LeftUpperLeg','LeftLowerLeg','LeftFoot','RightUpperLeg','RightLowerLeg','RightFoot']
PAR = {'Hips':None,'Spine':'Hips','Chest':'Spine','Neck':'Chest','Head':'Neck','LeftShoulder':'Chest','LeftUpperArm':'LeftShoulder','LeftLowerArm':'LeftUpperArm',
       'LeftHand':'LeftLowerArm','RightShoulder':'Chest','RightUpperArm':'RightShoulder','RightLowerArm':'RightUpperArm','RightHand':'RightLowerArm',
       'LeftUpperLeg':'Hips','LeftLowerLeg':'LeftUpperLeg','LeftFoot':'LeftLowerLeg','RightUpperLeg':'Hips','RightLowerLeg':'RightUpperLeg','RightFoot':'RightLowerLeg'}
SOLE_C = np.array([0, -0.045 - 0.012, -0.048]); SOLE_H = np.array([0.053, 0, 0.1375])
SOLE = np.array([SOLE_C + SOLE_H * np.array([sx, 0, sz]) for sx in (-1, 0, 1) for sz in (-1, -0.5, 0, 0.5, 1)])
def quat2mat(q):
    x, y, z, w = [q[..., i] for i in range(4)]
    R = np.stack([1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w), 2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w), 2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)], -1)
    return R.reshape(q.shape[:-1] + (3, 3))
def qang(a, b): return 2 * np.arccos(np.clip(np.abs(np.sum(a * b, -1)), 0, 1))
def load_glb(path):
    b = open(path, 'rb').read(); jl = struct.unpack('<I', b[12:16])[0]; doc = json.loads(b[20:20 + jl]); bin_ = b[20 + jl + 8:]
    def acc(i):
        a = doc['accessors'][i]; v = doc['bufferViews'][a['bufferView']]; n = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
        dt = {5126: '<f4', 5123: '<u2'}[a['componentType']]; off = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(bin_, dt, a['count'] * n, off).reshape(a['count'], n).astype(np.float64)
    nodes = doc['nodes']; rest = {}; Q = {}; hy = None; hxz = None
    for nd in nodes:
        if nd.get('name') in RIG: rest[nd['name']] = np.array(nd.get('translation', [0, 0, 0]), float)
    an = doc['animations'][0]; times = None
    for ch in an['channels']:
        s = an['samplers'][ch['sampler']]; nm = nodes[ch['target']['node']]['name']; out = acc(s['output']); times = acc(s['input'])[:, 0]
        if ch['target']['path'] == 'rotation': Q[nm] = out
        elif ch['target']['path'] == 'translation' and nm == 'Hips': hy = out[:, 1]; hxz = out[:, [0, 2]]
    T = len(times)
    for bn in RIG: Q.setdefault(bn, np.tile([0, 0, 0, 1.0], (T, 1)))
    if hy is None: hy = np.full(T, rest['Hips'][1]); hxz = np.zeros((T, 2))
    return dict(name=an.get('name', os.path.basename(path)), Q=Q, hy=hy, hxz=hxz, times=times, rest=rest)
def fk(Q, rest, root):
    GR = {}; GP = {}
    for b in RIG:
        R = quat2mat(Q[b]); p = PAR[b]
        if p is None: GR[b] = R; GP[b] = root.copy()
        else: GR[b] = GR[p] @ R; GP[b] = GP[p] + np.einsum('tij,j->ti', GR[p], rest[b])
    return GP, GR
def check(path, speed=0.0, rate=1.0, contact=0.02, fps=30.0):
    c = load_glb(path); Q, hy, rest = c['Q'], c['hy'], c['rest']; T = len(hy)
    # loop detection: a closing key equal to the first key (the KINETIC writer appends frame 0 at the end of loop clips)
    close = max(float(np.degrees(qang(Q[b][-1], Q[b][0]))) for b in RIG); dup = close < 0.5 and abs(hy[-1] - hy[0]) < 1e-4 and T > 2
    n = T - 1 if dup else T
    root = np.zeros((T, 3)); root[:, 1] = hy; root[:, 0] = c['hxz'][:, 0]; root[:, 2] = c['hxz'][:, 1]
    GP, GR = fk(Q, rest, root)
    v_auth = speed / rate if rate > 0 else 0.0  # root travel per clip second
    t = np.arange(T) / fps
    res = dict(clip=os.path.basename(path), frames=n, seconds=round(n / fps, 3), closing_key=dup, game_speed_mps=speed, rate=rate, authored_mps=round(v_auth, 3))
    feet = {}
    for side in ('Left', 'Right'):
        fb = side + 'Foot'; S = GP[fb][:, None, :] + np.einsum('tij,kj->tki', GR[fb], SOLE)  # [T,K,3]
        W = S.copy(); W[:, :, 2] -= v_auth * t[:, None]  # world (body moves along -Z)
        low = S[:, :, 1].min(1); kmin = S[:, :, 1].argmin(1); fmin = low[:n].min()
        on = low[:n] < fmin + contact
        segs = []; k = 0
        idx = list(range(n))
        if on.all(): segs = [idx]
        else:
            start = int(np.argmin(on)) if dup else 0  # start scanning on a swing frame for loops so a contact over the seam stays whole
            cur = []
            for j in range(n):
                f = (start + j) % n if dup else j
                if on[f]: cur.append(f)
                elif cur: segs.append(cur); cur = []
            if cur: segs.append(cur)
        per = []; sp = []; ph = []
        for sgm in segs:
            d = 0.0
            for a in range(len(sgm) - 1):
                f0 = sgm[a]; f1 = sgm[a + 1]; kk = kmin[f0]
                p0 = W[f0, kk]; p1 = W[f1, kk].copy()
                if dup and f1 < f0: p1[2] -= v_auth * n / fps  # wrapped over the loop seam
                step = float(np.linalg.norm((p1 - p0)[[0, 2]])); d += step; sp.append(step * fps * rate)
            per.append(d * 100); ph.extend(list(S[sgm, kmin[sgm], 1]))
        feet[side] = dict(contacts=len(segs), contact_frames=[len(s) for s in segs], slide_cm_per_contact_mean=round(float(np.mean(per)), 2) if per else None,
                          slide_cm_per_contact_max=round(float(np.max(per)), 2) if per else None, slide_mps_game_median=round(float(np.median(sp)), 3) if sp else None,
                          lowest_sole_m=round(float(low[:n].min()), 4), planted_sole_mean_m=round(float(np.mean(ph)), 4) if ph else None)
    res['feet'] = feet
    allp = np.concatenate([np.stack([GP[b][:n] for b in RIG], 1)] + [GP[s + 'Foot'][:n, None, :] + np.einsum('tij,kj->tki', GR[s + 'Foot'][:n], SOLE) for s in ('Left', 'Right')], 1)
    res['lowest_sole_m'] = min(feet['Left']['lowest_sole_m'], feet['Right']['lowest_sole_m']); res['lowest_any_m'] = round(float(allp[:, :, 1].min()), 4)
    res['hips_y_m'] = [round(float(hy[:n].min()), 3), round(float(hy[:n].max()), 3), round(float(hy[:n].max() - hy[:n].min()), 3)]
    steps = {b: np.degrees(qang(Q[b][1:n], Q[b][:n - 1])) for b in RIG}; mx = max(float(s.max()) for s in steps.values())
    seam = {b: float(np.degrees(qang(Q[b][n - 1], Q[b][0]))) for b in RIG}; sb = max(seam, key=seam.get)
    pos_seam = max(float(np.linalg.norm(GP[b][n - 1] - GP[b][0])) for b in RIG)
    res['loop'] = dict(closing_key_residual_deg=round(close, 3), seam_step_deg=round(seam[sb], 1), seam_step_bone=sb, max_interior_step_deg=round(mx, 1),
                       seam_pos_step_m=round(pos_seam, 3), note='loop' if dup else 'not a loop: seam fields compare the last frame with the first')
    return res
if __name__ == '__main__':
    ap = argparse.ArgumentParser(); ap.add_argument('glb', nargs='+'); ap.add_argument('--speed', type=float, default=0.0); ap.add_argument('--rate', type=float, default=1.0)
    ap.add_argument('--contact', type=float, default=0.02); ap.add_argument('--json', default='')
    a = ap.parse_args(); out = [check(g, a.speed, a.rate, a.contact) for g in a.glb]
    for r in out: print(json.dumps(r))
    if a.json: json.dump(out, open(a.json, 'w'), indent=1)
