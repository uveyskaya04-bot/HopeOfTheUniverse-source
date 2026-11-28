-- Keep appearance selection independent from the engine's combined multiplier.
-- This coordinator never infers a native factor from an already combined value.
local M={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
function M.new(forms,healthLimit)
    local s={index=1,nativeFactor=1,growthFactor=1,revision=0,ownDepth=0,nativeActive=false}
    function s:setForm(index)
        assert(forms[index], 'Invalid Goku form')
        self.index=index;self.revision=self.revision+1
    end
    function s:nativeResult(factor,active)
        if self.ownDepth>0 then return false end
        assert(type(active)=='boolean','Native state must be boolean')
        if not active then factor=1 end
        assert(finite(factor) and factor>0,'Invalid native multiplier')
        self.nativeFactor=factor;self.nativeActive=active;self.revision=self.revision+1
        return true
    end
    function s:withOwnedWrite(fn)
        self.ownDepth=self.ownDepth+1
        local ok,result=pcall(fn)
        self.ownDepth=self.ownDepth-1
        if not ok then error(result) end
        return result
    end
    function s:effective()
        local value=(forms[self.index].multiplier+0.0)*self.nativeFactor*(self.growthFactor or 1)
        assert(finite(value) and value>0,'Combined multiplier overflow')
        return value
    end
    function s:values(base)
        local factor=self:effective()
        local health=healthLimit
        assert(finite(base.health) and base.health>=1 and finite(base.ki) and base.ki>0)
        if base.health<=healthLimit/factor then health=base.health*(factor+0.0) end
        local ki=base.ki*factor
        assert(finite(ki),'Ki overflow')
        local damage={}
        for name,value in pairs(base.damage) do
            assert(finite(value) and value>=0,'Invalid baseline damage')
            local scale=factor
            if name=='ArrowProjectileDamage' and ((forms[self.index].name~='Base' and forms[self.index].name~='BlackBase' and forms[self.index].name~='BrolyBase') or self.nativeActive) then scale=scale/2 end
            damage[name]=value*scale
            assert(finite(damage[name]),'Damage overflow')
        end
        return {factor=factor,health=health,ki=ki,damage=damage,form=forms[self.index].name}
    end
    return s
end
return M
