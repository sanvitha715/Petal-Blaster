pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
-- sanvitha vallem
-- petal blaster
-- shoot cracked walls to survive
-- flappy-bird style shmup game

local state       -- "title" | "play" | "over"
local score, hi, lives
local ship
local bullets, walls, enemies, petals
local frame, spawn_t, diff
local shake, shake_t

function _init()
  hi = hi or 0
  state = "title"
  frame = 0
  reset_game()
end

function reset_game()
  score   = 0
  lives   = 3
  frame   = 0
  spawn_t = 0
  diff    = 1
  shake_t = 0

  ship = {
    x=20, y=64,
    vy=0,
    grav=0.18,
    thrust=-3.2,
    w=10, h=6,
    inv=0,
    shoot_cd=0,
  }

  bullets  = {}
  walls    = {}
  enemies  = {}
  petals   = {}
end

function _update()
  frame += 1
  if shake_t > 0 then shake_t -= 1 end

  if state == "title" then
    if btnp(4) or btnp(5) then
      state = "play"
    end
    return
  end

  if state == "over" then
    if btnp(4) or btnp(5) then
      reset_game()
      state = "play"
    end
    return
  end

  -- play state
  update_ship()
  update_bullets()
  update_walls()
  update_enemies()
  update_petals()
  update_spawns()
  check_collisions()

  -- score trickle
  if frame % 6 == 0 then score += 1 end
  diff = 1 + frame * 0.0018
end

function update_ship()
  -- thrust
  if btn(4) or btn(0) or btn(2) then
    ship.vy = ship.thrust
  end

  ship.vy += ship.grav
  ship.y  += ship.vy

  -- clamp
  if ship.y < 0 then ship.y = 0 ship.vy = 0 end
  if ship.y + ship.h > 128 then
    ship.y = 128 - ship.h
    ship.vy = 0
  end

  if ship.inv  > 0 then ship.inv  -= 1 end
  if ship.shoot_cd > 0 then ship.shoot_cd -= 1 end

  -- shoot
  if (btn(5) or btn(1)) and ship.shoot_cd <= 0 then
    add(bullets, {
      x=ship.x+ship.w, y=ship.y+2,
      vx=4.5, vy=0, life=60
    })
    ship.shoot_cd = 10
    spawn_petal(ship.x+ship.w, ship.y+2, 14, 3) -- pink burst
  end
end

function update_bullets()
  for b in all(bullets) do
    b.x += b.vx
    b.life -= 1
    if b.x > 128 or b.life <= 0 then del(bullets, b) end
  end
end

function update_walls()
  for w in all(walls) do
    w.x += w.vx
    if w.x + w.wd < 0 then del(walls, w) end
  end
end

function spawn_wall()
  local spd     = -(1.0 + diff * 0.35)
  local gap     = max(28, 50 - diff * 3)
  local gy      = 10 + rnd(128 - gap - 20)
  local cracked = rnd(1) < 0.35
  local hp      = cracked and 2 or 99

  -- top wall
  add(walls, {
    x=130, y=0, wd=8, ht=gy,
    vx=spd, hp=hp, cracked=cracked,
    flowers=make_flower_list(gy)
  })
  -- bottom wall
  add(walls, {
    x=130, y=gy+gap, wd=8, ht=128-(gy+gap),
    vx=spd, hp=hp, cracked=cracked,
    flowers=make_flower_list(128-(gy+gap))
  })
end

function make_flower_list(h)
  local fl = {}
  local y = 4
  while y < h - 4 do
    add(fl, {oy=y, col=flwr_col()})
    y += 10 + rnd(6)
  end
  return fl
end

function flwr_col()
  local cols = {8, 9, 10, 11, 12, 13, 14}
  return cols[1+flr(rnd(#cols))]
end

function update_enemies()
  for e in all(enemies) do
    e.x += e.vx
    e.wave += 0.06
    e.y += sin(e.wave) * e.amp
    e.shoot_t -= 1

    if e.shoot_t <= 0 then
      local dx = ship.x - e.x
      local dy = (ship.y+3) - (e.y+3)
      local ln = sqrt(dx*dx + dy*dy)
      if ln > 0 then
        local spd = 1.5 + diff * 0.15
        add(enemies, {
          x=e.x, y=e.y+3,
          vx=dx/ln*spd, vy=dy/ln*spd,
          w=4, h=2, hp=1,
          is_bullet=true,
          wave=0, amp=0, shoot_t=9999,
          life=120
        })
      end
      e.shoot_t = flr(80 - diff*6 + rnd(50))
    end

    if e.is_bullet then
      e.life -= 1
      if e.life <= 0 then del(enemies, e) end
    end

    if e.x + e.w < 0 then del(enemies, e) end
  end
end

function spawn_enemy()
  local spd = -(0.7 + diff * 0.25 + rnd(0.4))
  add(enemies, {
    x=132, y=8+rnd(108),
    vx=spd, vy=0,
    w=8, h=6, hp=1+flr(diff*0.3),
    is_bullet=false,
    wave=rnd(6), amp=0.3+rnd(0.5),
    shoot_t=flr(60+rnd(60))
  })
end

function spawn_petal(x, y, col, n)
  for i=1,n do
    local a = rnd(1)
    local s = 1 + rnd(2)
    add(petals, {
      x=x, y=y,
      vx=cos(a)*s, vy=sin(a)*s,
      col=col,
      life=15+rnd(20),
      max_life=35,
    })
  end
end

function update_petals()
  for p in all(petals) do
    p.x += p.vx
    p.y += p.vy
    p.vy += 0.04
    p.life -= 1
    if p.life <= 0 then del(petals, p) end
  end
end

function update_spawns()
  spawn_t -= 1
  if spawn_t <= 0 then
    if rnd(1) < 0.55 then
      spawn_wall()
    else
      spawn_enemy()
    end
    spawn_t = max(55, 120 - frame*0.12)
  end
end

function check_collisions()
  -- bullets vs walls
  for b in all(bullets) do
    for w in all(walls) do
      if rect_hit(b.x,b.y,3,3, w.x,w.y,w.wd,w.ht) then
        if w.hp < 99 then
          w.hp -= 1
          del(bullets, b)
          spawn_petal(b.x, b.y, 14, 4)
          if w.hp <= 0 then
            score += 25
            spawn_petal(w.x+4, w.y+w.ht/2, 11, 10)
            del(walls, w)
          end
        end
        break
      end
    end
  end

  -- bullets vs enemies
  for b in all(bullets) do
    for e in all(enemies) do
      if not e.is_bullet and rect_hit(b.x,b.y,3,3, e.x,e.y,e.w,e.h) then
        e.hp -= 1
        del(bullets, b)
        spawn_petal(e.x+4, e.y+3, 8, 5)
        if e.hp <= 0 then
          score += 10
          spawn_petal(e.x+4, e.y+3, 14, 10)
          del(enemies, e)
        end
        break
      end
    end
  end

  -- ship vs walls & enemies
  if ship.inv <= 0 then
    local sx,sy = ship.x+2, ship.y+1
    local sw,sh = ship.w-4, ship.h-2
    for w in all(walls) do
      if rect_hit(sx,sy,sw,sh, w.x,w.y,w.wd,w.ht) then
        take_damage() return
      end
    end
    for e in all(enemies) do
      if rect_hit(sx,sy,sw,sh, e.x,e.y,e.w,e.h) then
        take_damage() return
      end
    end
  end
end

function take_damage()
  lives -= 1
  ship.inv = 80
  shake_t = 16
  spawn_petal(ship.x+5, ship.y+3, 7, 18)
  if lives <= 0 then
    hi = max(hi, score)
    state = "over"
  end
end

function rect_hit(ax,ay,aw,ah, bx,by,bw,bh)
  return ax<bx+bw and ax+aw>bx and ay<by+bh and ay+ah>by
end

function _draw()
  local ox,oy = 0,0
  if shake_t > 0 then
    ox = flr(rnd(4)-2)
    oy = flr(rnd(4)-2)
  end

 -- sky blue background
  cls(12) 

  camera(ox, oy)

  if state == "title" then
    draw_title()
  elseif state == "play" then
    draw_bg()
    draw_walls()
    draw_enemies()
    draw_bullets()
    draw_petals()
    draw_ship()
    draw_hud()
  elseif state == "over" then
    draw_bg()
    draw_walls()
    draw_enemies()
    draw_petals()
    draw_hud()
    draw_over()
  end

  camera()
end

function draw_bg()
  -- blue sky
  rectfill(0,0,127,79, 12)

  -- green ground
  rectfill(0,80,127,127, 11)
  -- darker ground line
  rectfill(0,86,127,127, 3)
  -- bright grass strip 
  rectfill(0,80,127,85, 11)

  -- sun 
  circfill(112, 12, 8, 10)
  circfill(112, 12, 6, 9)

  -- moving clouds
  draw_cloud(10 + (frame*0.3)%150, 10, 22, 8)
  draw_cloud(70 + (frame*0.2)%180, 18, 18, 7)
  draw_cloud(105 + (frame*0.15)%200, 8, 16, 6)

  -- cute flowers on ground
  local fpos = {4,16,28,37,50,62,74,86,95,108,120}
  local fcols = {8,14,8,9,14,8,14,9,8,14,9}
  for i=1,#fpos do
    local fx = fpos[i]
    local fy = 83
    local fc = fcols[i]
    -- petals 
    pset(fx,   fy-2, fc)
    pset(fx,   fy+2, fc)
    pset(fx-2, fy,   fc)
    pset(fx+2, fy,   fc)
    -- center
    pset(fx,   fy,   10)
    -- stem
    pset(fx, fy+3, 11)
    pset(fx, fy+4, 11)
  end
end

function draw_cloud(x, y, w, h)
  local xw = x % 128
  rectfill(xw,   y,   xw+w,   y+h,   7)
  rectfill(xw+4, y-3, xw+w-4, y+h-2, 7)
  rectfill(xw+8, y-5, xw+w-8, y+h-4, 7)
  -- wrap around screen edge
  if xw + w > 128 then
    local ox2 = xw - 128
    rectfill(ox2,   y,   ox2+w,   y+h,   7)
    rectfill(ox2+4, y-3, ox2+w-4, y+h-2, 7)
  end
end

function draw_walls()
  for w in all(walls) do
    -- brown trunk base
    local col = w.cracked and 4 or 4
    rectfill(w.x, w.y, w.x+w.wd-1, w.y+w.ht-1, col)
    -- green vines around the middle
    local mx = w.x + flr(w.wd/2) - 1
    rectfill(mx, w.y, mx+2, w.y+w.ht-1, 3)
    -- dark brown outline
    rect(w.x, w.y, w.x+w.wd-1, w.y+w.ht-1, 4)
    -- wood grain lines
    for gy=w.y+3,w.y+w.ht-2,5 do
      line(w.x+1, gy, w.x+w.wd-2, gy, 9)
    end

    -- flowers on wall
    for f in all(w.flowers) do
      local fy = w.y + f.oy
      if fy < w.y + w.ht - 2 then
        pset(w.x+4, fy,   f.col)
        pset(w.x+3, fy-1, f.col)
        pset(w.x+5, fy-1, f.col)
        pset(w.x+4, fy-2, f.col)
        pset(w.x+4, fy-1, 10)  -- center yellow
      end
    end

    -- crack lines on fragile walls
    if w.cracked then
      local cx = w.x + 2
      line(cx, w.y+2,   cx-1, w.y+8,   0)
      line(cx-1, w.y+8, cx+1, w.y+14,  0)
      line(cx+1, w.y+14, cx,  w.y+20,  0)
    end
  end
end

function draw_enemies()
  for e in all(enemies) do
    if e.is_bullet then
      -- enemy thorn bullet
      pset(e.x,   e.y, 8)
      pset(e.x+1, e.y, 8)
      pset(e.x+2, e.y, 8)
      pset(e.x+3, e.y, 9)
    else
      -- bug/bee enemy
      local pct = e.hp / (1+flr(diff*0.3))
      local col = pct > 0.5 and 9 or 8
      rectfill(e.x+2, e.y,   e.x+5, e.y+5, col)
      rectfill(e.x,   e.y+2, e.x+7, e.y+3, col)
      -- wings
      pset(e.x,   e.y+1, 7)
      pset(e.x+1, e.y,   7)
      pset(e.x+6, e.y+1, 7)
      pset(e.x+7, e.y,   7)
      -- eye
      pset(e.x+5, e.y+2, 0)
    end
  end
end

function draw_bullets()
  for b in all(bullets) do
    -- petal bullet
    pset(b.x,   b.y, 14)
    pset(b.x+1, b.y, 7)
    pset(b.x+2, b.y, 14)
    pset(b.x-1, b.y, 14)
    pset(b.x,   b.y-1, 14)
    pset(b.x,   b.y+1, 14)
    -- yellow center 
    pset(b.x,   b.y,   10)  
  end
end

function draw_petals()
  for p in all(petals) do
    local a = p.life / p.max_life
    if a > 0.5 then
      pset(p.x, p.y, p.col)
    elseif a > 0.2 then
      pset(p.x, p.y, 5)
    end
  end
end

function draw_ship()
  -- blink
  if ship.inv > 0 and ship.inv % 6 < 3 then return end

  local x, y = ship.x, ship.y

  -- body
  rectfill(x+3, y+1, x+9,  y+4, 12)
  rectfill(x+1, y+2, x+10, y+3, 12)
  -- nose
  pset(x+10, y+2, 7)
  pset(x+11, y+2, 7)
  -- wings
  rectfill(x,   y+1, x+3, y+2, 1)
  rectfill(x,   y+3, x+3, y+4, 1)
  -- engine  
  -- flower alternating from pink & yellow
  if frame%4 < 2 then
    pset(x,   y+2, 14)
    pset(x-1, y+2, 9)
  else
    pset(x,   y+2, 10)
    pset(x-1, y+2, 14)
  end
end

function draw_hud()
  -- score
  print("score:"..score, 2, 2, 7)
  -- high score
  print("best:"..hi, 80, 2, 5)
  -- lives/hearts
  for i=1,3 do
    local col = i <= lives and 8 or 5
    local lx  = 2 + (i-1)*8
    pset(lx,   121, col)
    pset(lx+1, 120, col)
    pset(lx+2, 121, col)
    pset(lx+1, 122, col)
    pset(lx,   122, col)
    pset(lx+2, 122, col)
    pset(lx+1, 123, col)
  end
end

function draw_title()
  -- blue sky
  rectfill(0,0,127,127,12)
  -- green ground
  rectfill(0,80,127,127,3)
  rectfill(0,80,127,85,11)

  -- clouds
  draw_cloud(20,10,24,8)
  draw_cloud(75,18,18,7)

  -- sun
  circfill(110,12,8,10)
  circfill(110,12,6,9)

  -- flowers on ground
  local fpos = {4,16,28,37,50,62,74,86,95,108,120}
  local fcols = {8,14,8,9,14,8,14,9,8,14,9}
  for i=1,#fpos do
    local fx = fpos[i]
    local fy = 83
    local fc = fcols[i]
    pset(fx,   fy-2, fc)
    pset(fx,   fy+2, fc)
    pset(fx-2, fy,   fc)
    pset(fx+2, fy,   fc)
    pset(fx,   fy,   10)
    pset(fx, fy+3, 11)
    pset(fx, fy+4, 11)
  end

  -- title
  print("petal blaster", 28, 28, 11)
  print("petal blaster", 27, 27, 7)

  -- instructions
  if frame%30 < 20 then
    print("press z/x to thrust + shoot", 18, 55, 10)
    print("press x to start", 20, 65, 7)
  end

  print("shoot the walls and enemies!", 8, 100, 8)
end

--  game over screen
function draw_over()
  rectfill(20,40,107,90, 0)
  rect(20,40,107,90, 14)

  print("shattered!", 34, 48, 8)
  print("score:"..score, 34, 60, 7)
  print("best: "..hi,    34, 70, 10)

  if frame%30 < 20 then
    print("press \142 retry", 28, 82, 14)
  end
end

__label__
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cc777777cccccccccccccccccc77777777ccccccccccccccccccccccccccccccccc9999ccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cc777777cccccccccccccccccc77777777cccccccccccccccccccccccccccccccc999999cccccccccccccccccccccccccccccccccccccccccccccccccccccccc
ccc7777ccccccccccccccccccc77777777cccccccccccccccccccccccccccccccc999999cccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc99cccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc
cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc

