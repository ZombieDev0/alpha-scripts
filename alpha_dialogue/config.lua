Config = {}

-- Streaming distance for dynamic NPC spawning/despawning
Config.SpawnDistance = 45.0

-- Distance to interact via target or prompt
Config.InteractDistance = 2.5

-- Cinematic camera settings during conversation
Config.Camera = {
    transitionInTime = 800,  -- ms
    transitionOutTime = 600, -- ms
    fov = 36.0,              -- Field of view for cinematic portrait framing
    distance = 1.35,         -- Distance in front of NPC
    heightOffset = 0.62,     -- Vertical height offset relative to NPC root
}

-- Typing effect speed (milliseconds per character)
Config.TypingSpeed = 24

-- Dialogue Trees & NPC Spawns
Config.Dialogues = {
    ['dock_foreman'] = {
        npc = {
            id = 'dock_foreman',
            model = 's_m_m_dockwork_01',
            coords = vec4(-341.28, -2785.45, 5.0, 85.0),
            scenario = 'WORLD_HUMAN_CLIPBOARD',
            name = 'Frank Reynolds',
            role = 'Port Supervisor',
        },
        initialNode = 'start',
        nodes = {
            ['start'] = {
                text = "Keep your boots out of the way of the cranes, pal. We've got eighteen container ships docking before sundown. You looking for work or just getting in my hair?",
                options = {
                    {
                        label = "I'm looking to earn some honest cash.",
                        next = "ask_work"
                    },
                    {
                        label = "Heard you might know where some off-manifest cargo goes.",
                        next = "ask_shady"
                    },
                    {
                        label = "Just passing through. Take care.",
                        next = "close"
                    }
                }
            },
            ['ask_work'] = {
                text = "Always short on hands. I need someone to carry this cargo inventory list down to the warehouse supervisor at Terminal 4. Can I trust you not to lose it?",
                options = {
                    {
                        label = "Consider it done. Hand it over.",
                        next = "manifest_taken",
                        action = {
                            type = 'give_item',
                            item = 'water', -- Example item available in ox_inventory
                            count = 1,
                            setFlag = 'dock_job_active',
                            message = 'Received cargo manifest & hydration pack.'
                        }
                    },
                    {
                        label = "Sounds like too much walking. I'll pass.",
                        next = "start"
                    }
                }
            },
            ['manifest_taken'] = {
                text = "Good. Don't stop for coffee on the way. Once you deliver it, head to the payment window. Now get moving.",
                options = {
                    {
                        label = "On my way, Frank.",
                        next = "close"
                    }
                }
            },
            ['ask_shady'] = {
                text = "Lower your voice! You think I'm suicidal? If you're looking for unmarked crates, you go talk to Marcus down by the railway arches in Cypress Flats. And don't mention my name unless you want a wrench to the skull.",
                options = {
                    {
                        label = "Cypress Flats, got it. Thanks for the heads up.",
                        next = "close",
                        action = {
                            type = 'set_flag',
                            flag = 'heard_about_marcus'
                        }
                    },
                    {
                        label = "Forget I asked. Let's talk about normal work.",
                        next = "ask_work"
                    }
                }
            }
        }
    },

    ['shady_informant'] = {
        npc = {
            id = 'shady_informant',
            model = 'g_m_y_salvagoon_01',
            coords = vec4(972.18, -1828.61, 31.14, 355.0),
            scenario = 'WORLD_HUMAN_SMOKING',
            name = 'Marcus "Raven"',
            role = 'Underground Broker',
        },
        initialNode = 'start',
        nodes = {
            ['start'] = {
                text = "You're standing in the wrong alley, friend. Unless you brought something green or you know who sent you, you've got three seconds to turn around.",
                options = {
                    {
                        label = "Frank from the docks sent me. He said you have supplies.",
                        next = "check_frank",
                        condition = {
                            type = 'flag',
                            flag = 'heard_about_marcus',
                            failMessage = "You don't know who sent you."
                        }
                    },
                    {
                        label = "I've got cash. That usually speaks all languages. ($150)",
                        next = "bribe_success",
                        condition = {
                            type = 'money',
                            moneyType = 'cash',
                            amount = 150,
                            failMessage = "You don't have $150 cash."
                        },
                        action = {
                            type = 'take_money',
                            moneyType = 'cash',
                            amount = 150,
                            setFlag = 'bribed_marcus',
                            message = 'Paid $150 cash.'
                        }
                    },
                    {
                        label = "My mistake. Walking away now.",
                        next = "close"
                    }
                }
            },
            ['check_frank'] = {
                text = "Old Frank, huh? Still breathing down at the docks? Alright, that buys you sixty seconds of my time. What do you need: equipment, or a location?",
                options = {
                    {
                        label = "I need a standard lockpick for emergency doors.",
                        next = "give_lockpick",
                        condition = {
                            type = 'money',
                            moneyType = 'cash',
                            amount = 100,
                            failMessage = "Lockpick costs $100 cash."
                        },
                        action = {
                            type = 'take_money',
                            moneyType = 'cash',
                            amount = 100,
                            giveItem = 'lockpick',
                            giveCount = 1,
                            message = 'Purchased 1x Lockpick for $100.'
                        }
                    },
                    {
                        label = "I want to know where the high-tier security transport stops.",
                        next = "heist_tip",
                        action = {
                            type = 'set_flag',
                            flag = 'transport_intel'
                        }
                    },
                    {
                        label = "I'll come back later.",
                        next = "close"
                    }
                }
            },
            ['bribe_success'] = {
                text = "Money always clears the air. Now that we understand each other, what can Raven do for you today?",
                options = {
                    {
                        label = "Sell me a lockpick ($100).",
                        next = "give_lockpick",
                        condition = {
                            type = 'money',
                            moneyType = 'cash',
                            amount = 100,
                            failMessage = "Need $100 cash."
                        },
                        action = {
                            type = 'take_money',
                            moneyType = 'cash',
                            amount = 100,
                            giveItem = 'lockpick',
                            giveCount = 1,
                            message = 'Purchased 1x Lockpick for $100.'
                        }
                    },
                    {
                        label = "I'm good for now.",
                        next = "close"
                    }
                }
            },
            ['give_lockpick'] = {
                text = "Keep it concealed. If the cops catch you carrying that in your pockets, you didn't buy it here.",
                options = {
                    {
                        label = "Pleasure doing business.",
                        next = "close"
                    }
                }
            },
            ['heist_tip'] = {
                text = "Armored trucks usually stop behind the Legion Square bank every Thursday at 03:00. Bring thermite or don't bother showing up.",
                options = {
                    {
                        label = "Valuable intel. Thanks.",
                        next = "close"
                    }
                }
            }
        }
    }
}

